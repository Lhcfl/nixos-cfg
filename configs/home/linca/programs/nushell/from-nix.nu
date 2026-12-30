export def "from nix" [] {
  let nixexpr = $in
  let tmpfile = mktemp --suffix .nix
  'let 
    match = x: handler: handler.${x} or handler.default;
    sanitize = x: match (builtins.typeOf x) {
      set = builtins.mapAttrs (_: sanitize) x;
      list = map sanitize x;
      lambda = let args = builtins.attrNames (builtins.functionArgs x);
        in "<lambda {" + builtins.concatStringsSep ", " args + "}>";
      default = x;
    };
    in sanitize (' + $nixexpr + ")" | save -f --raw $tmpfile;
  try {
    nix eval --json --file $tmpfile | from json
  } finally {
    rm $tmpfile
  }
}

export def "to nix" [] {
  let jsontxt = $in | to json | to json 
  let tmpfile = mktemp --suffix .nix
  "builtins.fromJSON " + $jsontxt | save -f --raw $tmpfile
  try {
    return (nix eval --file $tmpfile)
  } finally {
    rm $tmpfile
  }
}