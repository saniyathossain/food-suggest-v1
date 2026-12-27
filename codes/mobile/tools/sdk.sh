# Finds the Flutter this app is built with: one copy a version for every project on this machine. Read by the other scripts.
FLUTTER_VERSION=3.50.4
FLUTTER_HOME="${FLUTTER_HOME:-$HOME/sdk/flutter/$FLUTTER_VERSION}"
if [ ! -x "$FLUTTER_HOME/bin/flutter" ]; then
  echo "Flutter $FLUTTER_VERSION is not in $FLUTTER_HOME. Unpack it there, or name its folder in FLUTTER_HOME." >&2
  exit 1
fi
PATH="$FLUTTER_HOME/bin:$PATH"
