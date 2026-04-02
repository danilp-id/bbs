# bbs

A simple online forum written in Prolog. Try it out now at [bbs.soclearn.org](https://bbs.soclearn.org)

For now it only allows creating threads and replies to the threads.

Contributions are welcome!

## Quick roadmap

- Finish tag support
- Enable file uploads
- Moderation support

## Running you own instance

Simplest way is to use docker, just run `docker compose up`.

Then init the database with:
```bash
psql -U postgres -h localhost -c 'CREATE DATABASE bbs;'
psql -U postgres -h localhost -d bbs -f migrations/init_db.sql
```

Without docker, setup postgres (you can launch just the postgres in docker with `docker compose up db`), and then open `scryer-prolog` and run:

```prolog
?- [server].
?- run.
```

Make sure you use the latest Scryer prolog from git because latest stable release (v0.10.0 at the time of writing) has a bug that prevents builtin http server from working correctly.

## Acknowledgements

Special thanks goes to [Adrián Arroyo](https://github.com/aarroyoc) for developing [postgresql-prolog](https://github.com/aarroyoc/postgresql-prolog) and [teruel](https://github.com/aarroyoc/teruel) and to [Scryer Prolog](https://github.com/mthom/scryer-prolog) developers without whom this project would not be possible.
