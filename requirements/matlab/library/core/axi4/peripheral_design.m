%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Copyright (c) 2020-2024 by the author(s)                                      ##
%%                                                                               ##
%% Permission is hereby granted, free of charge, to any person obtaining a copy  ##
%% of this software and associated documentation files (the "Software"), to deal ##
%% in the Software without restriction, including without limitation the rights  ##
%% to use, copy, modify, merge, publish, distribute, sublicense, and/or sell     ##
%% copies of the Software, and to permit persons to whom the Software is         ##
%% furnished to do so, subject to the following conditions:                      ##
%%                                                                               ##
%% The above copyright notice and this permission notice shall be included in    ##
%% all copies or substantial portions of the Software.                           ##
%%                                                                               ##
%% THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR    ##
%% IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,      ##
%% FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE   ##
%% AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER        ##
%% LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, ##
%% OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN     ##
%% THE SOFTWARE.                                                                 ##
%%                                                                               ##
%% ============================================================================= ##
%% Author(s):                                                                    ##
%%   Paco Reina Campo <pacoreinacampo@queenfield.tech>                           ##
%%                                                                               ##
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

classdef peripheral_design < handle
    % Multi-port static RAM with a UART-derived bus adapter on each port.
    % tick takes and returns one cell per bus port. Cell 1 corresponds to HDL port 0.
    % The separate reset flag is shared. Reads sample the old RAM value, and
    % overlapping writes give the lowest port index priority per byte.

    properties (SetAccess = private)
        base_addr
        depth_words
        ports
        cycle = 0
    end

    properties (Access = private)
        memory
        states
        write_request
    end

    methods
        function responses = tick(obj, requests, reset)
            % Sample and advance one clock with independent per-port bus input.
            if nargin < 2 || isempty(requests)
                requests = repmat({struct()}, 1, obj.ports);
            end
            if nargin < 3
                reset = false;
            end
            assert(iscell(requests) && numel(requests) == obj.ports && ...
                all(cellfun(@(req) isstruct(req) && isscalar(req) && ~isfield(req, 'aresetn'), requests(:))), ...
                'MPRAM:Input', 'Provide one signal structure per port and use the shared reset flag');
            validateattributes(reset, {'numeric','logical'}, {'scalar','binary'});

            % Work on independent next states. All adapters see the same pre-edge RAM.
            next_states = obj.states;
            writes = cell(1, obj.ports);
            responses = cell(1, obj.ports);
            for port = 1:obj.ports
                obj.write_request = [];
                request = requests{port};
                request.aresetn = ~reset;
                [responses{port}, next_states{port}] = obj.target_tick(next_states{port}, request);
                writes{port} = obj.write_request;
            end

            % Commit in descending order so the lowest port wins on colliding bytes.
            for port = obj.ports:-1:1
                write = writes{port};
                if ~isempty(write)
                    prior = obj.memory(write.index);
                    obj.memory(write.index) = bitor(bitand(prior, bitcmp(write.mask)), write.data);
                end
            end
            obj.write_request = [];
            obj.states = next_states;
            obj.cycle = obj.cycle + 1;
        end

        function out = reset(obj)
            % Reset every bus interface together, preserving the memory contents.
            out = obj.tick([], true);
        end

        function data = peek(obj, address)
            % Inspect a complete RAM word by byte address without advancing a clock.
            data = obj.read_word(address);
        end
    end

    methods (Access = private)
        function configure(obj, base_addr, depth_words, ports, address_limit)
            if nargin < 5
                address_limit = 2^32;
            end
            validateattributes(depth_words, {'numeric'}, ...
                {'scalar', 'real', 'finite', 'integer', '>=', 1, '<=', 536870911});
            validateattributes(base_addr, {'numeric'}, {'scalar', 'real', 'finite', 'integer', '>=', 0});
            assert(mod(base_addr, 4) == 0 && double(base_addr) + 4 * double(depth_words) <= address_limit, ...
                'MPRAM:Config', 'The RAM window must be aligned and fit in the address space');
            obj.depth_words = double(depth_words);
            obj.memory = zeros(1, obj.depth_words, 'uint32');
            validateattributes(ports, {'numeric'}, {'scalar', 'real', 'finite', 'integer', '>=', 1});
            obj.base_addr = double(base_addr);
            obj.ports = double(ports);
            obj.states = repmat({obj.initial_state()}, 1, obj.ports);
        end

        function index = decode(obj, address)
            address = double(address);
            assert(isscalar(address) && isfinite(address) && address == floor(address) && ...
                address >= obj.base_addr && address < obj.base_addr + 4 * obj.depth_words, ...
                'MPRAM:Decode', 'Address outside the RAM window');
            index = 1 + floor((address - obj.base_addr) / 4);
        end

        function value = read_word(obj, address, lanes)
            if nargin < 3
                lanes = 15;
            end
            value = bitand(obj.memory(obj.decode(address)), obj.byte_mask(lanes));
        end

        function write_word(obj, address, data, strobe)
            index = obj.decode(address);
            mask = obj.byte_mask(strobe);
            validateattributes(data, {'numeric'}, {'scalar', 'real', 'finite', 'integer', '>=', 0, '<=', 4294967295});
            % Record one write without mutating the pre-edge memory.
            obj.write_request = struct('index', index, 'mask', mask, 'data', uint32(data));
        end
    end

    properties (Constant)
        AXI_ADDR_WIDTH = 32;
        AXI_DATA_WIDTH = 32;
        AXI_STRB_WIDTH = 4;
        OKAY = 0;
        EXOKAY = 1;
        SLVERR = 2;
        DECERR = 3;
        FIXED = 0;
        INCR = 1;
        WRAP = 2;
    end

    properties (SetAccess = private)
        id_width
    end

    methods
        function obj = peripheral_design(base_addr, depth_words, ports, id_width)
            if nargin < 1
                base_addr = 0;
            end
            if nargin < 2
                depth_words = 256;
            end
            if nargin < 3
                ports = 2;
            end
            if nargin < 4
                id_width = 4;
            end
            obj.configure(base_addr, depth_words, ports);
            validateattributes(id_width, {'numeric'}, {'scalar', 'integer', '>=', 1, '<=', 16});
            obj.id_width = id_width;
        end
    end

    methods (Access = private)
        % Buffer independent address and data handshakes and hold B and R responses under backpressure.
        function [o, state] = target_tick(obj, state, varargin)
            s = obj.inputs(struct('awvalid', false, 'awaddr', 0, 'awlen', 0, 'awsize', 2, ...
                'awburst', 1, 'awid', 0, 'awlock', 0, 'awcache', 0, 'awprot', 0, 'awqos', 0, 'awregion', 0, ...
                'wvalid', false, 'wdata', 0, 'wstrb', 15, 'wlast', true, 'bready', false, ...
                'arvalid', false, 'araddr', 0, 'arlen', 0, 'arsize', 2, 'arburst', 1, 'arid', 0, 'arlock', 0, ...
                'arcache', 0, 'arprot', 0, 'arqos', 0, 'arregion', 0, 'rready', false, 'aresetn', true), varargin{:});
            if ~s.aresetn
                state = obj.initial_state();
            end
            o = struct('awready', s.aresetn && isempty(state.aw) && isempty(state.b), ...
                'wready', s.aresetn && isempty(state.w) && isempty(state.b), ...
                'arready', s.aresetn && isempty(state.ar) && isempty(state.r), ...
                'bvalid', ~isempty(state.b), 'bid', 0, 'bresp', obj.OKAY, 'rvalid', ~isempty(state.r), ...
                'rid', 0, 'rdata', uint32(0), 'rresp', obj.OKAY, 'rlast', false);
            if o.bvalid
                o.bid = state.b.ident;
                o.bresp = state.b.resp;
            end
            if o.rvalid
                o.rid = state.r.ident;
                o.rdata = state.r.data;
                o.rresp = state.r.resp;
                o.rlast = state.r.last;
            end
            if ~s.aresetn
                return;
            end
            if o.bvalid && s.bready
                state.b = [];
            end
            if o.rvalid && s.rready
                if state.r.last
                    state.ar = [];
                end
                state.r = [];
            end
            if s.awvalid && o.awready
                state.aw = obj.burst(s.awaddr, s.awlen, s.awsize, s.awburst, s.awid, s.awlock);
            end
            if s.arvalid && o.arready
                state.ar = obj.burst(s.araddr, s.arlen, s.arsize, s.arburst, s.arid, s.arlock);
            end
            if s.wvalid && o.wready
                state.w = struct('data', s.wdata, 'strobe', s.wstrb, 'last', logical(s.wlast));
            end
            % Buffer W independently so write data may precede its address.
            if ~isempty(state.aw) && ~isempty(state.w)
                t = state.aw;
                w = state.w;
                expected = t.index == t.count;
                if w.last ~= expected
                    t.resp = max(t.resp, obj.SLVERR);
                elseif ~isempty(t.addresses)
                    a = t.addresses(t.index);
                    try
                        obj.byte_mask(w.strobe);
                        assert(bitand(uint32(w.strobe), bitcmp(obj.lanes(a, t.size))) == 0, ...
                            'MPRAM:Access', 'Strobe outside transfer lanes');
                        obj.write_word(a, w.data, w.strobe);
                    catch exc
                        if ~obj.is_bus_error(exc)
                            rethrow(exc);
                        end
                        t.resp = max(t.resp, obj.error_response(exc));
                    end
                end
                state.w = [];
                t.index = t.index+1;
                state.aw = t;
                if expected || w.last
                    state.b = struct('ident', t.ident, 'resp', t.resp);
                    state.aw = [];
                end
            elseif ~isempty(state.ar) && isempty(state.r)
                t = state.ar;
                d = uint32(0);
                resp = t.resp;
                if ~isempty(t.addresses)
                    a = t.addresses(t.index);
                    try
                        d = obj.read_word(a, obj.lanes(a, t.size));
                    catch exc
                        if ~obj.is_bus_error(exc)
                            rethrow(exc);
                        end
                        resp = obj.error_response(exc);
                    end
                end
                state.r = struct('ident', t.ident, 'data', d, 'resp', resp, 'last', t.index == t.count);
                t.index = t.index+1;
                state.ar = t;
            end
        end
    end

    methods (Access = private)
        % Validate the burst and compute beat addresses without crossing a 4 KiB boundary.
        function t = burst(obj, address, len, size_code, kind, ident, lock)
            a = double(address);
            n = double(len)+1;
            z = double(size_code);
            count_valid = isscalar(n) && isfinite(n) && n == floor(n) && n >= 1 && n <= 256;
            valid = count_valid && any(z == [0 1 2]) && a >= 0 && a <= 4294967295 && a == floor(a) && ...
                mod(a, 2^z) == 0 && any(kind == [obj.FIXED obj.INCR obj.WRAP]) && ~lock && ...
                (kind ~= obj.FIXED || n <= 16) && (kind ~= obj.WRAP || any(n == [2 4 8 16])) && ...
                ident >= 0 && ident<2^obj.id_width && ident == floor(ident);
            addresses = [];
            if valid
                step = 2^z;
                boundary = floor(a/(n*step))*(n*step);
                if kind == obj.FIXED
                    addresses = repmat(a, 1, n);
                else
                    addresses = a+(0:n-1)*step;
                end
                if kind == obj.WRAP
                    addresses = boundary+mod(addresses-boundary, n*step);
                end
                valid = all(floor(addresses/4096) == floor(a/4096)) && ...
                    all(floor((addresses+step-1)/4096) == floor(a/4096)) && all(addresses+step-1 <= 4294967295);
            end
            resp = obj.OKAY;
            if ~valid
                addresses = [];
                resp = obj.SLVERR;
            end
            t = struct('addresses', addresses, 'count', max(1, min(n, 256)), 'index', 1, 'size', z, 'ident', ident, 'resp', resp);
        end

        % Translate an address decode or register access failure to an AXI4 response.
        function r = error_response(obj, exc)
            r = obj.SLVERR;
            if strcmp(exc.identifier, 'MPRAM:Decode')
                r = obj.DECERR;
            end
        end

        function state = initial_state(~)
            state = struct();
            state.aw = [];;
            state.ar = [];;
            state.w = [];;
            state.b = [];;
            state.r = [];;
        end
    end

    methods (Static, Access = private)
        function s = inputs(s, varargin)
            if numel(varargin) == 1 && isstruct(varargin{1})
                t = varargin{1};
                assert(isscalar(t), 'MPRAM:Input', 'Expected scalar structure');
                names = fieldnames(t);
                for k = 1:numel(names)
                    n = names{k};
                    assert(isfield(s, n), 'MPRAM:Input', 'Unknown field: %s', n);
                    s.(n) = t.(n);
                end
            else
                assert(mod(numel(varargin), 2) == 0, 'MPRAM:Input', 'Expected name/value pairs');
                for k = 1:2:numel(varargin)
                    n = char(varargin{k});
                    assert(isfield(s, n), 'MPRAM:Input', 'Unknown field: %s', n);
                    s.(n) = varargin{k+1};
                end
            end
        end

        function s = lanes(address, size_code)
            a = double(address);
            n = double(size_code);
            assert(isscalar(a) && isfinite(a) && a >= 0 && a <= 4294967295 && a == floor(a) && ...
                isscalar(n) && any(n == [0 1 2]) && mod(a, 2^n) == 0, 'MPRAM:Access', 'Unsupported size or alignment');
            s = uint32((2^(2^n)-1)*2^mod(a, 4));
        end

        function mask = byte_mask(strobe)
            validateattributes(strobe, {'numeric', 'logical'}, {'scalar', 'real', 'finite', 'integer', 'nonnegative', '<=', 15});
            mask = uint32(0);
            for k = 0:3
                if bitget(uint32(strobe), k+1)
                    mask = bitor(mask, bitshift(uint32(255), 8*k));
                end
            end
        end

        function yes = is_bus_error(exc)
            yes = strncmp(exc.identifier, 'MPRAM:', 6) || strncmp(exc.identifier, 'MATLAB:expected', 15) || ...
                strncmp(exc.identifier, 'MATLAB:validators:', 18) || strncmp(exc.identifier, 'Octave:invalid-input-arg', 24);
        end

        function n = wait_count(n)
            validateattributes(n, {'numeric'}, {'scalar', 'real', 'finite', 'integer', 'nonnegative'});
            n = double(n);
        end
    end
end
