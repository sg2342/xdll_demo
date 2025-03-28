-module(xdll_demo_nif).

-export([test/0]).
-nif([test/0]).
-on_load(init/0).

-spec test() -> term().
test() ->
    erlang:nif_error({nif_not_loaded, ?MODULE, line, ?LINE}).

init() ->
    {ok, Beam, _} = erl_prim_loader:get_file(code:which(?MODULE)),
    {ok, {?MODULE, [{"Meta", Meta}]}} = beam_lib:chunks(Beam, ["Meta"]),
    {'_xdll', XDLL} = lists:keyfind('_xdll', 1, binary_to_term(Meta)),
    Family = element(1, os:type()),
    {LoadPath, Path} = tempfile(Family),
    ok = file:write_file(Path, XDLL),
    case Family of
	unix ->
            ok = erlang:load_nif(LoadPath, ""),
	    file:delete(Path);
	win32 ->
    	    Cleanup = "timer:sleep(500),file:delete(\\\"" ++ Path
		++ "\\\"),erlang:halt(0).",
            erlang:load_nif(LoadPath, Cleanup)
    end.

tempfile(unix) -> tempfile("/var/tmp/", ".so");
tempfile(win32) -> tempfile(os:getenv("TEMP"), ".dll").

tempfile(TempDir, Extension) ->
    FN = binary_to_list(binary:encode_hex(crypto:strong_rand_bytes(32))),
    LoadPath = filename:join(TempDir, FN),
    {LoadPath, LoadPath ++ Extension}.
