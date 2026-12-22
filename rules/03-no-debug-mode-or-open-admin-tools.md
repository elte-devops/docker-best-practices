# Don't run debug mode or open admin tools

[← Back to the index](../README.md)

> **Rule:** services on shared servers run in production mode, and
> admin tools are never left open without a strong password.

## Debug and development servers

**Don't** serve your app to the public like this:

| Framework | Don't | Do |
|---|---|---|
| Flask | `flask run --debug`, `app.run(debug=True)` | `gunicorn --bind 0.0.0.0:8000 app:app`, debug off |
| Django | `DEBUG = True`, `manage.py runserver` | `DEBUG = False`, `gunicorn` / `uvicorn` |
| Node.js | `npm run dev`, `nodemon`, `vite dev` | `npm run build`, then `node` / a static web server |
| PHP / Laravel | `php artisan serve`, `APP_DEBUG=true` | `php-fpm` + nginx, `APP_DEBUG=false` |

Why:

- **Debug pages can let visitors run code.** The Flask/Werkzeug debugger is an
  interactive Python console in the browser. Django and Laravel debug pages show
  sensitive settings and sometimes credentials.
- **Development servers aren't built for real traffic or real attackers.** Their
  own documentation says not to use them in production.
- Auto-reload and file watchers waste CPU on a shared server.

Check your framework's production instructions. If it reads `APP_ENV`,
pass it explicitly under the service's `environment:` settings. Putting
`APP_ENV=production` in `.env` alone doesn't send it to the container.
For Python, remember that the string `"False"` is truthy. Parse the value
explicitly and default debug mode to off.

## Admin and data tools

Tools like **phpMyAdmin, Adminer, Mongo Express, pgAdmin, Portainer, Jupyter,
Redis Commander** can expose sensitive data. Some, such as Jupyter, can also run code. A tool with Docker socket access can control your containers.

- Keep them off public routes whenever possible. Start only when needed
  with a [Compose profile](https://docs.docker.com/compose/how-tos/profiles/).
  `docker compose run` does not publish service ports by default.
- Ask IIG about a private access path and use MFA when supported. Check
  that an unauthenticated browser cannot see any data. Loopback on a
  shared machine still allows other local users to connect.
- **Never** run them without a password, with default credentials, or with
  Jupyter's token disabled (`--NotebookApp.token=''`, `--ServerApp.token=''`).
- **Do** remove them when they are no longer needed, and tell us so we can remove
  the proxy entry.
