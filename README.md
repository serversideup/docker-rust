<p align="center">
	<a href="https://github.com/serversideup/docker-rust"><img src="https://raw.githubusercontent.com/serversideup/docker-rust/main/.github/img/header.png" width="1280" alt="serversideup/rust: Docker images for running Laravel Rust"></a>
</p>
<p align="center">
	<a href="https://github.com/serversideup/docker-rust/blob/main/LICENSE" target="_blank"><img src="https://badgen.net/github/license/serversideup/docker-rust" alt="License"></a>
	<a href="https://serversideup.net/sponsor/"><img src="https://badgen.net/badge/icon/Support%20Us?label=GitHub%20Sponsors&color=orange" alt="Support us"></a>
	<a href="https://serversideup.net/discord"><img alt="Discord" src="https://img.shields.io/discord/910287105714954251?color=blueviolet"></a>
</p>

# serversideup/rust

Docker images for running [Laravel Rust](https://laravel.com/rust) apps on any server or platform you choose. We're building this in the open, and it isn't ready for you to run yet.

> [!NOTE]
> **We haven't published any images yet.** Laravel Rust is still in beta (0.x), and so is this project. We'll open it up for testing once things settle down. Watch this repo or join our [Discord](https://serversideup.net/discord) if you want to know when.

## A single binary makes life a lot easier

Laravel Rust compiles your entire app into one binary. If you've run PHP in production, you know what a big deal that is. You don't tune PHP-FPM, maintain an NGINX config, or install extensions. It just runs. That one binary is your web server, your queue worker, and your scheduler.

## But there's still some sysadmin work to do

A binary still needs a good home. Out of the box, Laravel Rust listens on `127.0.0.1`, which you can't reach from outside a container. It needs its views and `public/` folder next to it, plus a `storage/` folder it can write to without running as root. Your migrations need to run before new code takes traffic. Your workers need health checks too.

That's the same kind of work we do in [serversideup/php](https://github.com/serversideup/docker-php), our Docker images for PHP and Laravel. Here's what we're bringing over to Laravel Rust:

- Your app runs as `www-data` instead of root. The app files are owned by root, which means the app can read them but can't change them.
- It listens on `0.0.0.0:8080` out of the box.
- Your app runs as PID 1. When you run `docker stop`, it finishes the requests in progress before it exits.
- Set `AUTORUN_ENABLED=true` to run your migrations before the web server starts. Your queue worker and scheduler skip that step.
- One image runs your web server, `queue:work`, and `schedule:work`, with a health check for each.
- You pick Debian or Alpine, on amd64 or arm64.

## Where it's at today

In early testing, the official [Laravel Rust starter](https://github.com/laravel/rust) builds and runs on these images with Postgres, a queue worker, and the scheduler. That works on both Debian and Alpine.

A few things aren't covered yet:

- Inertia server-side rendering
- Reverb
- Running migrations safely when several web containers start at the same time

Once those are in a better spot, we'll publish images and open it up for testing. If you have ideas, jump into our [Discord](https://serversideup.net/discord) and let us know.

## Professional support
Need help running Laravel Rust in Docker?

- **[Managed Hosting](https://serversideup.net/hire-us/)** - CI/CD design, managed hosting, guaranteed uptime
- **[One-time Session](https://schedule.serversideup.net/team/serversideup/quick-chat-with-jay)** - Video + screen-sharing with core contributors
- **[Complete Development Team](https://serversideup.net/hire-us/)** - Get help from hardware to pixel and everything in between.

## Resources
- **[Laravel Rust docs](https://laravel.com/rust/docs)** for the framework itself.
- **[serversideup/php](https://github.com/serversideup/docker-php)** for our PHP and Laravel images.
- **[Discord](https://serversideup.net/discord)** for friendly support from the community and the team.
- **[GitHub](https://github.com/serversideup/docker-rust)** to watch the project as it comes together.

## Contributing
It's a little early for pull requests while we figure out the direction. If you have ideas or feedback, we'd love to hear them in our [Discord](https://serversideup.net/discord).

## License

GPL-3.0-or-later, the same as [serversideup/php](https://github.com/serversideup/docker-php).

<!-- serversideup-sponsors -->
## Our Sponsors
All of our software is free and open to the world. None of this can be brought to you without the financial backing of our sponsors.

<p align="center"><a href="https://github.com/sponsors/serversideup"><img src="https://521public.s3.amazonaws.com/serversideup/sponsors/sponsor-box.png" alt="Become a sponsor"></a></p>

### Platinum Sponsors
<a href="https://sevalla.com"><img src="https://serversideup.net/sponsors/sevalla.png" alt="Sevalla" width="500px"></a>

### Silver Sponsors
<a href="https://giga-infosystems.com"><img src="https://serversideup.net/sponsors/giga-infosystems.png" alt="GiGa infosystems" width="200px"></a>

### Bronze Sponsors
<a href="https://carepilot.com">CarePilot</a>

### Infrastructure Sponsors
These companies give us free access to the tools and infrastructure we use to build, test, and ship our open source projects. Their support helps our entire community.

<a href="https://depot.dev"><img src="https://serversideup.net/sponsors/depot.png" alt="Depot" width="250px"></a>&nbsp;&nbsp;<a href="https://hub.docker.com/u/serversideup"><img src="https://serversideup.net/sponsors/docker.png" alt="Docker" width="250px"></a>

### Individual Supporters
<a href="https://github.com/patrickkivits"><img src="https://github.com/patrickkivits.png?size=80" alt="patrickkivits" width="40px"></a>
<!-- serversideup-sponsors -->

<!-- serversideup-about -->
## About Us
We're [Dan](https://x.com/danpastori) and [Jay](https://x.com/jaydrogers) - a two-person team with a passion for open source products. We created [Server Side Up](https://serversideup.net) to help share what we learn.

<div align="center">

| <div align="center">Dan Pastori</div> | <div align="center">Jay Rogers</div> |
| --- | --- |
| <div align="center"><a href="https://x.com/danpastori"><img src="https://serversideup.net/wp-content/uploads/2023/08/dan.jpg" title="Dan Pastori" width="150px"></a><br /><a href="https://x.com/danpastori"><img src="https://serversideup.net/logos/x.svg" title="X" width="24px"></a><a href="https://github.com/danpastori"><img src="https://serversideup.net/logos/github.svg" title="GitHub" width="24px"></a></div> | <div align="center"><a href="https://x.com/jaydrogers"><img src="https://serversideup.net/wp-content/uploads/2023/08/jay.jpg" title="Jay Rogers" width="150px"></a><br /><a href="https://x.com/jaydrogers"><img src="https://serversideup.net/logos/x.svg" title="X" width="24px"></a><a href="https://github.com/jaydrogers"><img src="https://serversideup.net/logos/github.svg" title="GitHub" width="24px"></a></div> |

</div>

### Hire Us
Get two senior Laravel experts who deliver quality code with predictable monthly pricing. [Dan](https://x.com/danpastori) and [Jay](https://x.com/jaydrogers) have 30+ years of combined experience building scalable Laravel applications.

- **🎯 Complete Laravel expertise** - Full-stack development, CI/CD, database optimization, mobile apps
- **💰 Predictable pricing** - Fixed monthly subscription, no hourly billing surprises, 40%+ savings
- **⚡ Maximum productivity** - 90%+ development time, no meetings, results in days not weeks
- **🛡️ Risk-free** - 7-day money-back guarantee, cancel anytime

**[💬 Discuss Your Project →](https://serversideup.net/hire-us)**

### Find us at:

* **📖 [Blog](https://serversideup.net)** - Get the latest guides and free courses on all things web/mobile development.
* **🙋 [Community](https://community.serversideup.net)** - Get friendly help from our community members.
* **🤵‍♂️ [Get Professional Help](https://serversideup.net/professional-support)** - Get video + screen-sharing support from the core contributors.
* **💻 [GitHub](https://github.com/serversideup)** - Check out our other open source projects.
* **📫 [Newsletter](https://serversideup.net/subscribe)** - Skip the algorithms and get quality content right to your inbox.
* **🐥 [X (Twitter)](https://x.com/serversideup)** - You can also follow [Dan](https://x.com/danpastori) and [Jay](https://x.com/jaydrogers).
* **❤️ [Sponsor Us](https://github.com/sponsors/serversideup)** - Please consider sponsoring us so we can create more helpful resources.

## Our Products
If you appreciate this project, be sure to check out our other projects.

### 🛠️ Premium
- **[Self-Host Pro](https://selfhostpro.com)**: Sell self-hosted software in minutes.
- **[Spin Pro](https://getspin.pro)**: Production-ready Docker templates for shipping quickly.

### 🌍 Open Source
- **[Spin](https://serversideup.net/open-source/spin/)**: Docker Simplified. Deploy Anywhere. Zero Downtime. Any OS. <!-- repo:serversideup/spin -->
- **[Financial Freedom](https://serversideup.net/open-source/financial-freedom/)**: Open source alternative to Mint, YNAB, and more. <!-- repo:serversideup/financial-freedom -->
- **[AmplitudeJS](https://serversideup.net/open-source/amplitudejs/)**: Customize the design of any element of the HTML5 Audio Player. <!-- repo:521dimensions/amplitudejs -->
- **[webext-bridge](https://serversideup.net/open-source/webext-bridge/)**: Messaging in Web Extensions made easy. Batteries included. <!-- repo:serversideup/webext-bridge -->
- **[serversideup/ansible](https://github.com/serversideup/docker-ansible)**: Run Ansible anywhere with a lightweight and powerful Docker image. <!-- repo:serversideup/docker-ansible -->

### 📚 Books
- **[Building Browser Extensions](https://serversideup.net/products/building-multi-platform-browser-extensions/)**: Build browser extensions for Firefox, Chrome, and more.
- **[Ultimate Guide To Building APIs & SPAs](https://serversideup.net/products/ultimate-guide-to-building-apis-and-spas-with-laravel-and-nuxt3/)**: Build web and mobile apps from the same codebase.
<!-- serversideup-about -->
