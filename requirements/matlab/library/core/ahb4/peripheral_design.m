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
                all(cellfun(@(req) isstruct(req) && isscalar(req) && ~isfield(req, 'hresetn'), requests(:))), ...
                'MPRAM:Input', 'Provide one signal structure per port and use the shared reset flag');
            validateattributes(reset, {'numeric','logical'}, {'scalar','binary'});

            % Work on independent next states. All adapters see the same pre-edge RAM.
            next_states = obj.states;
            writes = cell(1, obj.ports);
            responses = cell(1, obj.ports);
            for port = 1:obj.ports
                obj.write_request = [];
                request = requests{port};
                request.hresetn = ~reset;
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
        HADDR_WIDTH = 32;
        HDATA_WIDTH = 32;
        IDLE = 0;
        BUSY = 1;
        NONSEQ = 2;
        SEQ = 3;
        OKAY = 0;
        ERROR = 1;
        SINGLE = 0;
        INCR = 1;
        WRAP4 = 2;
        INCR4 = 3;
        WRAP8 = 4;
        INCR8 = 5;
        WRAP16 = 6;
        INCR16 = 7;
    end

    properties (SetAccess = private)
        wait_states
    end

    methods
        function obj = peripheral_design(base_addr, depth_words, ports, wait_states)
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
                wait_states = 0;
            end
            obj.configure(base_addr, depth_words, ports);
            obj.wait_states = obj.wait_count(wait_states);
        end
    end

    methods (Access = private)
        % Advance the pipelined address and data phases, including wait states and the two-cycle ERROR response.
        function [o, state] = target_tick(obj, state, varargin)
            % Empty HREADY models a single slave tied to its own HREADYOUT.
            s = obj.inputs(struct('hsel', false, 'haddr', 0, 'htrans', 0, 'hwrite', false, 'hsize', 2, ...
                'hburst', 0, 'hprot', 0, 'hmastlock', false, 'hwdata', 0, 'hready', [], ...
                'hresetn', true), varargin{:});
            if ~s.hresetn
                state.pending = [];
                state.error_phase = false;
            end
            o = struct('hreadyout', logical(s.hresetn), 'hresp', obj.OKAY, 'hrdata', uint32(0));
            if ~s.hresetn
                return;
            end
            global_ready = isempty(s.hready) || logical(s.hready);
            if ~isempty(state.pending)
                p = state.pending;
                if state.error_phase
                    o.hresp = obj.ERROR;
                elseif p.wait > 0
                    o.hreadyout = false;
                    state.pending.wait = p.wait-1;
                else
                    try
                        m = obj.lanes(p.addr, p.size);
                        obj.decode(p.addr);
                        if p.write
                            if global_ready
                                obj.write_word(p.addr, s.hwdata, m);
                            end
                        else
                            o.hrdata = obj.read_word(p.addr, m);
                        end
                    catch exc
                        if ~obj.is_bus_error(exc)
                            rethrow(exc);
                        end
                        % First ERROR cycle stalls; second ERROR cycle terminates.
                        o.hreadyout = false;
                        o.hresp = obj.ERROR;
                        state.error_phase = true;
                    end
                end
            end
            if o.hreadyout && global_ready
                state.pending = [];
                state.error_phase = false;
                if s.hsel && any(s.htrans == [obj.NONSEQ obj.SEQ])
                    state.pending = struct('addr', s.haddr, 'size', s.hsize, 'write', s.hwrite, 'wait', obj.wait_states);
                end
            end
        end

        function state = initial_state(~)
            state = struct();
            state.pending = [];
            state.error_phase = false;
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
