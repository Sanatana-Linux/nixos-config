# Searching for and installing packages

> Written for Sara, but useful for anyone coming from Arch or similar.

NixOS manages packages declaratively — you add them to .nix files, rebuild, and they're installed. But sometimes you just want to try something without editing config files. Here's how.

## Finding packages

Start with option 1. If that doesn't find it, try the website. NUR and Google are last resorts.

| Priority | Method | Notes |
|----------|--------|-------|
| 1 | om search "package name" | CLI search, pipes through moar for colored output |
| 2 | [search.nixos.org/packages](https://search.nixos.org/packages) | Set the channel to "unstable" |
| 3 | [NUR](https://nur.nix-community.org/) | Like AUR but smaller. Search the [combined repo](https://github.com/nix-community/nur-combined) on GitHub. |
| 4 | Google | Search other people's NixOS configs. Sometimes a package is listed nowhere else. |

om search wraps nix search nixpkgs, so its full syntax works:

| Example | What it does |
|---------|--------------|
| om search firefox | Search by name |
| om search #gnome3 vala | Search within the gnome3 package set |
| om search "neovim --exclude 'python \| gui'" | Exclude results containing python or gui |

If you keep using a package you found this way, tell me and I'll add it to the config properly.

## Installing packages temporarily

These don't touch the system config. They're for trying things out.

| Method | How long it lasts |
|--------|-------------------|
| nix-shell -p package | That terminal session only |
| nix-env -iA nixos.package | Until garbage collection runs |
| nix profile install nixpkgs#package | Until you explicitly remove it |

Heads up: nix-env and nix profile don't play well together. If you use one, the other complains until you delete its profile file. Annoying, but that's how it is.
