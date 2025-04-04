#include <stdint.h>
#include <stdlib.h>

#ifdef _WIN32
#  include <process.h>
#endif
#include "erl_nif.h"

static ERL_NIF_TERM test_nif(ErlNifEnv* env, int argc,
			     const ERL_NIF_TERM argv[])
{
  return enif_make_atom(env, "hello_from_xdll_demo_nif");
}

static void on_halt(void *priv) {
#ifdef _WIN32
  // async spawn erl.exe to eval cleanup string
  char * args[9];
  args[0] = "erl";
  args[1] = "-noshell";
  args[2] = "-noinput";
  args[3] = "-nouser";
  args[4] = "-boot";
  args[5] = "start_clean";
  args[6] = "-eval";
  args[7] = (char*)priv;
  args[8] = NULL;
  _spawnvp(_P_DETACH, args[0], args);
#endif
}

int load(ErlNifEnv* env, void** priv, ERL_NIF_TERM cleanup) {
#ifdef _WIN32
  unsigned len;
  char *buf;
 
  // copy cleanup string to priv
  // setup delay_halt and on_halt
  if (enif_get_string_length(env, cleanup, &len, ERL_NIF_UTF8) &&
      NULL != (buf = (char*)enif_alloc(len + 1)) &&
      (int)(len + 1) == enif_get_string(env, cleanup, buf, len + 1, ERL_NIF_UTF8) &&
      0 == enif_set_option(env, ERL_NIF_OPT_DELAY_HALT) &&
      0 == enif_set_option(env, ERL_NIF_OPT_ON_HALT, &on_halt)) {
    *priv = buf;
    return 0;
  }
  return 1;
#else
  return 0;
#endif
}

static void unload(ErlNifEnv* env, void* priv) {
#ifdef _WIN32
  on_halt(priv);
#endif
}

static ErlNifFunc nif_funcs[] = {
  {"test", 0, test_nif}
};

ERL_NIF_INIT(xdll_demo_nif, nif_funcs, &load, NULL, NULL, &unload)
