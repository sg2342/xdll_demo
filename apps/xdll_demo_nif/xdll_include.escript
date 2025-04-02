#!/usr/bin/env escript
%% -*- erlang -*-

-define(K, '_xdll').

main([App, Mod, Dll]) ->

    {Osfamily, _} = Ostype = os:type(),
    BuildDir = os:getenv("REBAR_BUILD_DIR"),
    BeamFn = filename:join([BuildDir, "lib", App, "ebin", Mod]),

    %% read beam get chunks
    {ok, Beam0} = file:read_file(BeamFn),
    {ok, _, Chunks0} = beam_lib:all_chunks(Beam0),

    %% read dll
    Ext = case Osfamily of win32 -> ".dll"; unix -> ".so" end,
    DllFn = filename:join("priv", Dll ++ Ext),
    {ok, DllBin} = file:read_file(DllFn),

    %% inject DllBin into "Meta" chunk with key ?K
    T = {Ostype, DllBin},
    Chunks =
	case lists:keytake("Meta", 1, Chunks0) of
	    false -> [{"Meta", term_to_binary([{?K, [T]}])} | Chunks0];
	    {value, {"Meta", Meta0B}, Chunks1} ->
		Meta0 = binary_to_term(Meta0B),
		case lists:keyfind ('_xdll', 1, Meta0) of
		    false ->
			[{"Meta", term_to_binary(
				    lists:keystore(?K, 1, Meta0, {?K, [T]}))}
			| Chunks1];
		    {?K, XDLL0} ->
			XDLL = {?K, lists:keystore(Ostype, 1, XDLL0, T)},
			[{"Meta", term_to_binary(lists:keystore(?K, 1, Meta0, XDLL))}
			| Chunks1]
		end
	end,
    {ok, Beam} = beam_lib:build_module(Chunks),
    file:write_file(BeamFn, Beam).
