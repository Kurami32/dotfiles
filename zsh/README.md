The plugins and the theme are separate git repos

```zsh
mkdir -p ~/.zsh/plugins ~/.zsh/themes

git clone --depth 1 https://github.com/junegunn/fzf                              ~/.zsh/plugins/fzf
git clone --depth 1 https://github.com/MichaelAquilina/zsh-auto-notify           ~/.zsh/plugins/zsh-auto-notify
git clone --depth 1 https://github.com/zsh-users/zsh-autosuggestions             ~/.zsh/plugins/zsh-autosuggestions
git clone --depth 1 https://github.com/zsh-users/zsh-history-substring-search    ~/.zsh/plugins/zsh-history-substring-search
git clone --depth 1 https://github.com/zsh-users/zsh-syntax-highlighting         ~/.zsh/plugins/zsh-syntax-highlighting
git clone --depth 1 https://github.com/romkatv/powerlevel10k                     ~/.zsh/themes/powerlevel10k

~/.zsh/plugins/fzf/install --bin
```

`zshup` alias is what keeps them updated later
