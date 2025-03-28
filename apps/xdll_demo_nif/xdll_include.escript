#!/usr/bin/env escript
%% -*- erlang -*-


main([App, Mod, Dll]) ->
    BuildDir = os:getenv("REBAR_BUILD_DIR"),
    BeamFn = filename:join([BuildDir, "lib", App, "ebin", Mod]),
    {ok, Beam0} = file:read_file(BeamFn),
    {ok, _, Chunks0} = beam_lib:all_chunks(Beam0),

    Ext = case os:type() of {win32, _} -> ".dll"; {unix, _} -> ".so" end,
    DllFn = filename:join("priv", Dll ++ Ext),
    {ok, DllBin} = file:read_file(DllFn),
    Chunks =
	case lists:keytake("Meta", 1, Chunks0) of
	    false ->
		[{"Meta", term_to_binary([{x_dll, DllBin}])} | Chunks0];
	    {value, {"Meta", Meta0B}, Chunks1} ->
		Meta0 = binary_to_term(Meta0B),
		[{"Meta", term_to_binary([{'_xdll', DllBin} | Meta0])} | Chunks1]
	end,
    {ok, Beam} = beam_lib:build_module(Chunks),
    file:write_file(BeamFn, Beam).
