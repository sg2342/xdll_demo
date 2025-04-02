-module(xdll_demo_nif).

-export([test/0]).
-nif([test/0]).
-on_load(init/0).

-define(K, '_xdll').

-spec test() -> term().
test() ->
    erlang:nif_error({nif_not_loaded, ?MODULE, line, ?LINE}).

init() ->
    {Osfamily, _} = Ostype = os:type(),
    %% get dll from "Meta" chunk:
    %% we use erl_prim_loader here to make it work from within escript
    %% archives
    {ok, Beam, _} = erl_prim_loader:get_file(code:which(?MODULE)),
    {ok, {?MODULE, [{"Meta", Meta}]}} = beam_lib:chunks(Beam, ["Meta"]),
    {?K, XDLL} = lists:keyfind(?K, 1, binary_to_term(Meta)),
    {LoadPath, Path} = tempfile(Osfamily),
    {Ostype, Bin} = lists:keyfind(Ostype, 1, XDLL),

    %% write dll to temporary file
    ok = file:write_file(Path, Bin),
    case Osfamily of
	unix ->
	    %% easy mode: just nif_load and delete
            ok = erlang:load_nif(LoadPath, ""),
	    file:delete(Path);
	win32 ->
	    %% pass cleanup code as argument in load_nif since
	    %% win32 prevents deletion of the file as long as the dll is in use
	    Cleanup =
		"F=fun L(P)->case file:delete(P)of{error,eaccess}->" ++
		"timer:sleep(500),L(P);_->erlang:halt(0)end end,F(\\\"" ++
		Path ++ "\\\").",
            erlang:load_nif(LoadPath, Cleanup)
    end.

tempfile(unix) -> tempfile("/var/tmp/", ".so");
tempfile(win32) -> tempfile(os:getenv("TEMP"), ".dll").

tempfile(TempDir, Extension) ->
    FN = binary_to_list(binary:encode_hex(crypto:strong_rand_bytes(32))),
    LoadPath = filename:join(TempDir, FN),
    {LoadPath, LoadPath ++ Extension}.
