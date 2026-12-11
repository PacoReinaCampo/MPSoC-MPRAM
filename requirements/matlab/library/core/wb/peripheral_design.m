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
                all(cellfun(@(req) isstruct(req) && isscalar(req) && ~isfield(req, 'rst_i'), requests(:))), ...
                'MPRAM:Input', 'Provide one signal structure per port and use the shared reset flag');
            validateattributes(reset, {'numeric','logical'}, {'scalar','binary'});

            % Work on independent next states. All adapters see the same pre-edge RAM.
            next_states = obj.states;
            writes = cell(1, obj.ports);
            responses = cell(1, obj.ports);
            for port = 1:obj.ports
                obj.write_request = [];
                request = requests{port};
                request.rst_i = logical(reset);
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
        ADR_WIDTH = 32;
        DAT_WIDTH = 32;
        SEL_WIDTH = 4;
        CLASSIC = 0;
    end

    properties (SetAccess = private)
        wait_states
        word_addressed
    end

    methods
        function obj = peripheral_design(base_addr, depth_words, ports, wait_states, word_addressed)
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
            if nargin < 5
                word_addressed = false;
            end
            obj.configure(base_addr, depth_words, ports);
            obj.wait_states = obj.wait_count(wait_states);
            obj.word_addressed = logical(word_addressed);
        end
    end

    methods (Access = private)
        % Track the Classic cycle through wait states and terminate with ACK or ERR.
        function [out, state] = target_tick(obj, state, varargin)
            s = obj.inputs(struct('cyc_i', false, 'stb_i', false, 'we_i', false, 'adr_i', 0, ...
                'dat_i', 0, 'sel_i', 15, 'rst_i', false), varargin{:});
            if s.rst_i
                state.pending = [];
            end
            out = struct('ack_o', false, 'err_o', false, 'dat_o', uint32(0));
            if s.rst_i
                return;
            end
            request = [double(s.adr_i) double(s.we_i) double(s.dat_i) double(s.sel_i)];
            if ~(s.cyc_i && s.stb_i)
                state.pending = [];
            elseif isempty(state.pending) && obj.wait_states > 0
                state.pending = struct('request', request, 'wait', obj.wait_states - 1);
            elseif ~isempty(state.pending) && state.pending.wait > 0
                state.pending.wait = state.pending.wait-1;
            else
                try
                    assert(isempty(state.pending) || isequal(request, state.pending.request), 'MPRAM:Access', 'Wishbone controls changed');
                    a = double(s.adr_i)*(1+3*obj.word_addressed);
                    obj.lanes(a, 2);
                    obj.byte_mask(s.sel_i);
                    if s.we_i
                        obj.write_word(a, s.dat_i, s.sel_i);
                    elseif s.sel_i ~= 0
                        out.dat_o = obj.read_word(a, s.sel_i);
                    else
                        obj.decode(a);
                    end
                    out.ack_o = true;
                catch exc
                    if ~obj.is_bus_error(exc)
                        rethrow(exc);
                    end
                    out.err_o = true;
                end
                state.pending = [];
            end
        end

        function state = initial_state(~)
            state = struct();
            state.pending = [];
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
