#!/bin/bash

# Execute the command from docker run, if any.
# Otherwise start zsh, or sh if zsh is missing.
if [ "$#" -eq 0 ]; then
  if [ -x /bin/zsh ]; then set -- zsh; else set -- sh; fi
fi
exec "$@"
