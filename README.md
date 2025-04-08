# xdll_demo


escript executable with embedded dynamic library containing NIFs.

## Why

Want to ship a single executable with all dependencies (except the erlang runtime itself).

Since `erlang:load_nif/2` can only load from files: the executable must extract
any embedded dll to a temporary file, call `erlang:load_nif/2` and then remove the
temporary file.

## How

### Inject Dll into Beam

The rebar3 post compile shell hook apps/xdll_demo_nif/xdll_include.escript injects the
dll (which is built by the pre compile `pc` provider hook) into the "Meta" chunk of the
beam.


### on_load

`init/0` function named in the `-on_load()` directive of apps/xdll_demo_nif/src/xdll_demo_nif.erl:
- read .beam
- get dll from "Meta" chunk
- write temp file
- load_nif
- remove tempfile.

## Why Not

- erl_prim_loader:get_file/2
- "Meta" chunk
- Win32 voodo
- need to modify on_load code of dependencies

## Build/Test

    $ rebar3 escriptize
    $ ./_build/default/bin/xdll_demo
