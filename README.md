In this repo I store some of my dotfiles and also some random stuff just to have a backup somewhere else.
Feel free to check if you want anyways :p

I have a custom script that helps me with some backup chores:

```
./dotfiles.sh backup            # backups local files to the repo (this)
./dotfiles.sh restore           # repo -> machine (replaced files are saved in ~/.dotfiles-restore-backup/)
./dotfiles.sh packages          # reinstall packages from packages/*.txt
./dotfiles.sh backup --system   # also the /etc files in SYSTEM_FILES (needs sudo)
```
