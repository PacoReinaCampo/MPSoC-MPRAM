// Copyright (c) 2020-2024 by the author(s)                                      //
//                                                                               //
// Permission is hereby granted, free of charge, to any person obtaining a copy  //
// of this software and associated documentation files (the "Software"), to deal //
// in the Software without restriction, including without limitation the rights  //
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell     //
// copies of the Software, and to permit persons to whom the Software is         //
// furnished to do so, subject to the following conditions:                      //
//                                                                               //
// The above copyright notice and this permission notice shall be included in    //
// all copies or substantial portions of the Software.                           //
//                                                                               //
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR    //
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,      //
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE   //
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER        //
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, //
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN     //
// THE SOFTWARE.                                                                 //
//                                                                               //
// ============================================================================= //
// Author(s):                                                                    //
//   Paco Reina Campo <pacoreinacampo@queenfield.tech>                           //
//                                                                               //
///////////////////////////////////////////////////////////////////////////////////


#include "peripheral_design.hpp"

#include <algorithm>
#include <stdexcept>
#include <vector>

namespace mpsoc
{
namespace mpram
{
namespace ahb4
{

namespace detail
{
struct RamWrite {
    std::uint32_t offset, mask, data;
    bool valid;
};

struct BusState {

    bool pending, write, error_phase;
    std::uint32_t addr;
    unsigned size, wait;
    RamWrite writeback;
};

struct CoreState {
    std::vector<std::uint32_t> words;
    bool deferred, pending;
    std::uint32_t offset, mask, data;
};

struct ModelState {
    Config config;
    CoreState core;
    std::vector<BusState> ports;
    std::uint64_t cycle;
    std::uint64_t window;
};

/* Expand four byte enables to the corresponding little-endian data lanes. */
static std::uint32_t byte_mask(unsigned strobe)
{
    std::uint32_t mask = 0;
    for (unsigned lane = 0; lane < 4; ++lane) {
        if (strobe & (1u << lane))
            mask |= UINT32_C(0xff) << (8 * lane);
    }
    return mask;
}

/* Convert a naturally aligned size code into a nonzero byte-lane mask. */
static unsigned lanes(std::uint64_t address, unsigned size)
{
    if (size > 2 || address > UINT32_MAX)
        return 0;
    unsigned bytes = 1u << size;
    if (address & (bytes - 1))
        return 0;
    return ((1u << bytes) - 1) << (address & 3);
}

static bool in_window(const ModelState *m, std::uint32_t address);
static Status drive_transfer(ModelState *m, bool write, std::uint32_t address, unsigned size,
                             unsigned mask, std::uint32_t *value);
static Status read_word(ModelState *m, std::uint32_t address, unsigned strobe, bool commit,
                        std::uint32_t *value);
static Status write_word(ModelState *m, std::uint32_t address, unsigned strobe, std::uint32_t data);

/* RAM contents are initialized once and survive a bus reset. */
static bool core_init(ModelState *m)
{
    const Config *c = &m->config;
    if (!c->depth_words || c->depth_words > 536870911u || !c->ports)
        return false;
    m->window = static_cast<std::uint64_t>(c->depth_words) * 4;
    if (static_cast<std::uint64_t>(c->base_addr) + m->window > UINT64_C(0x100000000))
        return false;
    m->core.words.resize(c->depth_words);
    return true;
}

static void core_reset(ModelState *m)
{
    (void)m;
}

static Status core_read(ModelState *m, std::uint32_t offset, unsigned strobe, bool commit,
                        std::uint32_t *value)
{
    (void)strobe;
    (void)commit;
    *value = m->core.words[offset / 4];
    return PERIPHERAL_OK;
}

/* Apply only the enabled byte lanes, or defer the update for the shared RAM edge. */
static Status core_write(ModelState *m, std::uint32_t offset, unsigned strobe, std::uint32_t data)
{
    CoreState *c = &m->core;
    std::uint32_t mask = byte_mask(strobe);
    if (c->deferred) {
        c->pending = true;
        c->offset = offset;
        c->mask = mask;
        c->data = data;
    } else {
        std::uint32_t *word = &c->words[offset / 4];
        *word = (*word & ~mask) | (data & mask);
    }
    return PERIPHERAL_OK;
}

static void core_before(ModelState *m, const Input *i, Output *o)
{
    (void)m;
    (void)i;
    (void)o;
}

static void core_after(ModelState *m, const Input *i, const Output *o)
{
    (void)m;
    (void)i;
    (void)o;
}

/* Retire the current data phase before accepting the next address phase. */
static void bus_tick(ModelState *m, BusState *s, const Input *i, Output *o)
{
    o->hreadyout = true;
    if (i->reset)
        return;
    const bool global_ready = !i->hready_valid || i->hready;
    if (s->pending) {
        if (s->error_phase) {
            o->hresp = true;
        } else if (s->wait) {
            --s->wait;
            o->hreadyout = false;
        } else {
            unsigned select = lanes(s->addr, s->size);
            Status status = PERIPHERAL_OK;
            if (!select || !in_window(m, s->addr))
                status = PERIPHERAL_ACCESS_ERROR;
            else if (!s->write)
                status = read_word(m, s->addr, select, global_ready, &o->hrdata);
            else if (global_ready)
                status = write_word(m, s->addr, select, i->hwdata);
            if (status != PERIPHERAL_OK) {
                o->hresp = true;
                o->hreadyout = false;
                s->error_phase = true;
            }
        }
    }
    if (o->hreadyout && global_ready) {
        s->pending = i->hsel && (i->htrans == 2 || i->htrans == 3);
        s->error_phase = false;
        if (s->pending) {
            s->addr = i->haddr;
            s->size = i->hsize;
            s->write = i->hwrite;
            s->wait = m->config.wait_states;
        }
    }
}

/* Keep unmapped addresses distinct from access errors for protocols with both codes. */
static bool in_window(const ModelState *m, std::uint32_t address)
{
    return address >= m->config.base_addr && address - m->config.base_addr < m->window;
}

static Status read_word(ModelState *m, std::uint32_t address, unsigned strobe, bool commit,
                        std::uint32_t *value)
{
    *value = 0;
    if (!in_window(m, address))
        return PERIPHERAL_DECODE_ERROR;
    if (strobe > 15)
        return PERIPHERAL_ACCESS_ERROR;
    const std::uint32_t offset = (address - m->config.base_addr) & ~UINT32_C(3);
    Status status = core_read(m, offset, strobe, commit, value);
    *value &= byte_mask(strobe);
    return status;
}

static Status write_word(ModelState *m, std::uint32_t address, unsigned strobe, std::uint32_t data)
{
    if (!in_window(m, address))
        return PERIPHERAL_DECODE_ERROR;
    if (strobe > 15)
        return PERIPHERAL_ACCESS_ERROR;
    const std::uint32_t offset = (address - m->config.base_addr) & ~UINT32_C(3);
    return core_write(m, offset, strobe, data);
}

static Output tick(ModelState *m, const Input &i)
{
    const bool reset = i.reset;
    auto *s = &m->ports.front();
    if (reset) {
        std::fill(m->ports.begin(), m->ports.end(), BusState{});
        core_reset(m);
    }
    Output o{};
    core_before(m, &i, &o);
    bus_tick(m, s, &i, &o);
    if (!reset)
        core_after(m, &i, &o);
    ++m->cycle;
    return o;
}

static Status transfer(ModelState *m, bool write, std::uint32_t offset, unsigned bytes,
                       std::uint32_t *value)
{
    if (bytes != 1 && bytes != 2 && bytes != 4)
        return PERIPHERAL_ACCESS_ERROR;
    std::uint64_t address = static_cast<std::uint64_t>(m->config.base_addr) + offset;
    unsigned size = bytes == 4 ? 2 : bytes - 1;
    unsigned mask = lanes(address, size);
    if (!mask || (write && bytes < 4 && *value > ((1u << (8 * bytes)) - 1)))
        return PERIPHERAL_ACCESS_ERROR;

    const unsigned shift = 8 * (address & 3);
    std::uint32_t data = write ? *value << shift : 0;
    Status status =
        drive_transfer(m, write, static_cast<std::uint32_t>(address), size, mask, &data);
    if (status == PERIPHERAL_OK && !write)
        *value = (data & byte_mask(mask)) >> shift;
    return status;
}

static Status drive_transfer(ModelState *m, bool write, std::uint32_t address, unsigned size,
                             unsigned mask, std::uint32_t *value)
{
    (void)mask;
    Input i{};

    i.hsel = true;
    i.htrans = 2;
    i.hsize = size;
    i.haddr = address;
    i.hwrite = write;
    tick(m, i);
    i.hsel = false;
    i.htrans = 0;
    i.hwdata = *value;
    for (unsigned cycle = 0; cycle < m->config.timeout; ++cycle) {
        Output o = tick(m, i);
        if (o.hreadyout) {
            if (!write)
                *value = o.hrdata;
            return o.hresp ? PERIPHERAL_ACCESS_ERROR : PERIPHERAL_OK;
        }
    }
    return PERIPHERAL_TIMEOUT;
}

/* Each port sees memory before this edge. Commit reports in reverse priority order. */
static void tick_ports(ModelState *m, const Input *input, Output *output, bool reset)
{
    CoreState *ram = &m->core;
    ram->deferred = true;
    for (std::size_t port = 0; port < m->config.ports; ++port) {
        BusState *s = &m->ports[port];
        Input i{};
        Output o{};
        if (input)
            i = input[port];
        i.reset = reset;
        if (reset)
            *s = BusState{};
        ram->pending = false;
        bus_tick(m, s, &i, &o);
        s->writeback.valid = ram->pending;
        s->writeback.offset = ram->offset;
        s->writeback.mask = ram->mask;
        s->writeback.data = ram->data;
        if (output)
            output[port] = o;
    }
    for (std::size_t port = m->config.ports; port > 0; --port) {
        const RamWrite *w = &m->ports[port - 1].writeback;
        if (w->valid) {
            std::uint32_t *word = &ram->words[w->offset / 4];
            *word = (*word & ~w->mask) | (w->data & w->mask);
        }
    }
    ram->deferred = false;
    ++m->cycle;
}
} // namespace detail

Config PeripheralDesign::defaults() noexcept
{
    Config options{};
    options.base_addr = 0;
    options.id_width = 4;
    options.timeout = 32;
    options.depth_words = 256;
    options.ports = 2;
    return options;
}

PeripheralDesign::PeripheralDesign(const Config &config) : state_(new detail::ModelState{})
{
    auto *m = state_.get();
    m->config = config;
    if (m->config.base_addr % 4 || m->config.id_width < 1 || m->config.id_width > 16 ||
        !m->config.timeout || !detail::core_init(m) ||
        static_cast<std::uint64_t>(m->config.base_addr) + m->window > UINT64_C(0x100000000))
        throw std::invalid_argument("Invalid peripheral configuration");

    m->ports.resize(m->config.ports);
    detail::core_reset(m);
}

PeripheralDesign::~PeripheralDesign() = default;

Output PeripheralDesign::tick(const Input &input)
{
    return detail::tick(state_.get(), input);
}

Status PeripheralDesign::transfer(bool write, std::uint32_t offset, unsigned bytes,
                                  std::uint32_t &value)
{
    return detail::transfer(state_.get(), write, offset, bytes, &value);
}

Status PeripheralDesign::peek(std::uint32_t address, std::uint32_t &value) const
{
    return detail::read_word(state_.get(), address, 15, false, &value);
}

std::uint64_t PeripheralDesign::cycle() const noexcept
{
    return state_->cycle;
}

std::vector<Output> PeripheralDesign::tick_ports(const std::vector<Input> &input, bool reset)
{
    if (!input.empty() && input.size() != state_->ports.size())
        throw std::invalid_argument("Expected one input per RAM port");

    std::vector<Output> output(state_->ports.size());
    detail::tick_ports(state_.get(), input.empty() ? nullptr : input.data(), output.data(), reset);
    return output;
}

} // namespace ahb4
} // namespace mpram
} // namespace mpsoc
