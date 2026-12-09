# Download the stanli runtime used by brms(backend = "stanli").
# Run by default.nix's shellHook; does nothing if the runtime for the
# pinned stanli release is already in the user cache.
stanli::stanli_install()
