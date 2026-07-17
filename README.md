# Using Zellij for a better docker compose experience

In [a previous tutorial](https://dev.to/moofoo/docker-basics-using-tmux-and-tmuxinator-for-a-better-docker-compose-experience-43ma), I described how to use TMUX and tmuxinator to create basic configurable TUIs for docker compose projects which display service logs and open shell sessions in separate windows/panes, as an alternative to the standard concantenated compose service log output. One drawback of using TMUX for this is that it isn't particularly user friendly without messing with the TMUX configuration, even with tmuxinator helping to configure the layout.

This tutorial will show how to achieve a similar result (multiplexing `docker compose up` service logs, container shell sessions, and whatever else) using [Zellij](https://zellij.dev/). Zellij is a "Batteries Included" terminal multiplexer like TMUX which is both easy to configure and provides a much better user experience out-of-the-box.


### Article Index
- [Install Zellij and Clone the Tutorial Repo](#packages)
- [Starting the Docker Compose Zellij Session](#starting)
- [Configuring the Zellij Layout with KDL](#config)
- [Fixing mouse selection copy-to-clipboard for some terminal emulators](#copy)
- [Resources and Links](#resources)

## <u>Install Zellij and Clone the Tutorial Repo</u> <a name="packages"></a>

- [Install Zellij](https://zellij.dev/documentation/installation.html). I used homebrew: `brew install zellij`

- Clone the tutorial repo and open it with `git clone https://github.com/moofoo/compose-zellij-tutorial.git && cd compose-zellij-tutorial`

`compose-zellij-tutorial` should have the following files/directories:

```bash
|- apps
|  |- web
|  |- api
|- db
|  |- 01_schema.sql
|  |- 02_data.sql
|- docker-compose.yml
|- Dockerfile
|- zellij.kdl
|- README.md
|- up.sh
```

The Docker Compose project in the tutorial repo has four services (the [docker-compose.yml](https://github.com/moofoo/compose-zellij-tutorial/blob/main/docker-compose.yml))

- "web" runs a Vite dev server on http://localhost:5173
- "api" runs a NestJS dev server on http://localhost:3000
- "db" runs a Postgresql service
- "redis" runs (surprise) a Redis service.

The Zellij session layout has two tabs, each with four panes

- Tab "Log"
    - Logs from "web"
    - Logs from "api"
    - Logs from "db"
    - Logs from "redis"

- Tab "Shell"
    - Shell session in "web" container
    - Shell session in "api" container
    - PSQL session connected to "db"
    - [NestJS REPL](https://docs.nestjs.com/recipes/repl) running in "api" container

## <u>Starting the Docker Compose Zellij Session</u> <a name="starting"></a>

Here's the contents of the script [up.sh](https://github.com/moofoo/compose-zellij-tutorial/blob/main/up.sh), which starts docker compose and the zellij session. You can go ahead and run with `bash up.sh`, if you like:

```bash
#!/bin/bash

# Start the docker compose project in detached mode, waiting until services are running before continuing script execution.
docker compose up --wait -d

# Run Zellij with the layout defined in `zellij.kdl`
zellij --layout zellij.kdl

#Stop docker compose after Zellij exits
docker compose stop
```

Simple enough.

## <u>Configuring the Zellij Layout with KDL</u> <a name="config"></a>

Zellij uses [KDL](https://kdl.dev/) for configuration.

Here's the contents of [zellij.kdl](https://github.com/moofoo/compose-zellij-tutorial/blob/main/zellij.kdl):

```rust
/*
    The following three settings ensure only a single Zellij session is created for the docker compose project
    and that it won't stick around after exiting (normally or abnormally).
*/
session_name "compose-zellij-tutorial"
session_serialization false
on_force_close "quit"

layout {
    /*
        This defines the default layout for the two tabs in the layout ('Log' and 'Shell'), as well as any tabs created during the Zellij session.

        Top-down it shows the tab bar, the currently active tab's contents with 'children' (the panes), and lastly the (very helpful) Zellij status bar.
    */
    default_tab_template {
        pane size=1 borderless=true {
            plugin location="zellij:compact-bar"
        }

        children

        pane size=1 borderless=true {
            plugin location="zellij:status-bar"
        }
    }


    // Log tab
    tab name="Log" split_direction="horizontal" {
        pane split_direction="vertical" {

            // Web pane: docker compose logs --since=1s -f web
            pane name="Web" command="docker" {
                args "compose" "logs" "--since=1s" "-f" "web"
            }

            // API pane: docker compose logs --since=1s -f api
            pane name="API" command="docker" {
                args "compose" "logs" "--since=1s" "-f" "api"
            }

        }

        pane split_direction="vertical" {

            // DB pane: docker compose logs --since=1s -f db
            pane name="DB" command="docker" {
                args "compose" "logs" "--since=1s" "-f" "db"
            }

            // Redis pane: docker compose logs --since=1s -f redis
            pane name="Redis" command="docker" {
                    args "compose" "logs" "--since=1s" "-f" "redis"
            }
        }
    }

    //Shell tab
    tab name="Shell" split_direction="horizontal" {
        pane split_direction="vertical" {

            // Web pane: docker compose exec -w /usr/src/app web sh
            pane name="Web" command="docker" {
                args "compose" "exec" "-w" "/usr/src/app" "web" "sh"
            }

            // API pane: docker compose exec -w /usr/src/app api sh
            pane name="API" command="docker" {
                args "compose" "exec" "-w" "/usr/src/app" "api" "sh"
            }
        }

        pane split_direction="vertical" {

            // PSQL pane: docker compose exec db psql -U postgres -d tutorial_db
            pane name="PSQL" command="docker" {
                args "compose" "exec" "db" "psql" "-U" "postgres" "-d" "tutorial_db"
            }

            // NestJS Repl pane: docker compose exec -w /usr/src/app api npm run repl
            pane name="NestJS Repl" command="docker" {
                args "compose" "exec" "-w" "/usr/src/app" "api" "npm" "run" "repl"
            }
        }
    }
}
```

And here's the result:

The "Log" tab:

![Logs Tab](https://raw.githubusercontent.com/moofoo/compose-zellij-tutorial/refs/heads/main/media/logs_tab.png)

The "Shell" tab:

![Shell Tab](https://raw.githubusercontent.com/moofoo/compose-zellij-tutorial/refs/heads/main/media/shell_tab.png)

Note that `split_direction` refers to the orientation of the gap between child panes. In other words, if you want the child panes within a container pane/tab to be arranged horizontally, you would set `split_direction` to `vertical` on the container.

## <u>Fixing mouse selection copying for some terminal emulators</u> <a name="copy"></a>

Zellij has mouse-drag-select-to-copy functionality similar to TMUX, but it doesn't work with some terminal emulators. This was the case for me using GNOME terminal.

The way I fixed it was to first install `xclip` with `sudo apt update && sudo apt install xclip`

And then I added `copy_command "xclip -selection clipboard` to the top of zellij.kdl (outside of the layout block)

For more info, see [https://zellij.dev/documentation/faq.html#copy--paste-isnt-working-how-can-i-fix-this](https://zellij.dev/documentation/faq.html#copy--paste-isnt-working-how-can-i-fix-this)


## <u>Resources</u> <a name="resources"></a>

[Zellij Screencasts and Tutorials](https://zellij.dev/screencasts/) (the first two tutorials cover the basics of Zellij keyboard commands and interactivity)

[Zellij Documentation](https://zellij.dev/documentation/)

[Zellij default keybindings](https://github.com/zellij-org/zellij/blob/main/zellij-utils/assets/config/default.kdl)

[Awesome Zellij](https://github.com/zellij-org/awesome-zellij)

