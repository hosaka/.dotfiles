# lazygit verifies and shows commit signatures in its commit preview
#
# the git config is passed to lazygit only, exporting it from here would make
# every git command verify signatures and the extra lines break tools parsing
# `git log`
if has lazygit
  function lazygit --wraps lazygit -d 'lazygit, with commit signatures in the preview'
    GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=log.showSignature GIT_CONFIG_VALUE_0=true command lazygit $argv
  end
end
