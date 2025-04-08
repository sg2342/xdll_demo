#!/usr/bin/env escript
%% -*- erlang -*-

-define(K, '_xdll').

main([App, Mod, Dll]) ->

    {Osfamily, _} = Ostype = os:type(),
    BuildDir = os:getenv("REBAR_BUILD_DIR"),
    BeamFn = filename:join(["lib", App, "ebin", Mod]),

    %% read beam get chunks
    {ok, Beam0} = file:read_file(filename:join(BuildDir, BeamFn)),
    {ok, _, Chunks0} = beam_lib:all_chunks(Beam0),

    %% read dll
    Ext = case Osfamily of win32 -> ".dll"; unix -> ".so" end,
    DllFn = filename:join(["lib", App, "priv", Dll ++ Ext]),
    {ok, DllBin} = file:read_file(filename:join(BuildDir, DllFn)),

    io:format("~nInject ~p~n  into ~p~n~n", [DllFn, BeamFn]),
    %% inject DllBin into "Meta" chunk with key ?K
    Chunks = inject({Ostype, DllBin}, Chunks0),
    {ok, Beam} = beam_lib:build_module(Chunks),
    file:write_file(filename:join(BuildDir, BeamFn), Beam).

inject(T, Chunks0) ->
    case lists:keytake("Meta", 1, Chunks0) of
	false ->
	    [{"Meta", term_to_binary([{?K, [T]}])} | Chunks0];
	{value, {"Meta", MetaB}, Chunks} ->
	    [inject_meta(T, binary_to_term(MetaB)) | Chunks]
    end.


inject_meta({Ostype, _DllBin} = T, Meta) ->
    case lists:keyfind (?K, 1, Meta) of
	false ->
	    {"Meta", term_to_binary(lists:keystore(?K, 1, Meta, {?K, [T]}))};
	{?K, XDLL0} ->
	    XDLL = {?K, lists:keystore(Ostype, 1, XDLL0, T)},
	    {"Meta", term_to_binary(lists:keystore(?K, 1, Meta, XDLL))}
    end.
