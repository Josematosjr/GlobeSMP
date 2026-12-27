# Releasing Globe

Everything here happens on GitHub, in `.github/workflows/release.yml`:

1. Raise `VERSION` in `game/project/scripts/data.gd`. If anything in `launcher/src` changed, raise the version in `launcher/package.json` too.
2. Add `release/news/<date>-globe-<version>.md`. Its first line is the title in the launcher, its first paragraph the short note beside the update.
3. Open the pull request to `main`. It builds everything once for practice, with a key nobody trusts, and tries the server setup on a clean computer.
4. Merge it. GitHub builds both games and both launchers, signs them and puts them out as a release. The server looks every five minutes, warns the players for up to ten minutes, makes a backup, tries the new version out on a copy and switches. The last job waits for that, so a green tick means that players have it.

Without a new `VERSION`, merging changes nothing for the players.

It needs two settings in the repository, which `server/setup.sh` explains when it runs: the secret `GLOBE_SIGNING_KEY` and the variable `GLOBE_ADDRESS`. The key exists nowhere else but in Jose's password manager.

`fewer` (optional file here): names of counts that the next version lowers on purpose, one per line, for example `world.things.crop`. Delete it with the version after.
