# k9mail.app

This GitHub repository provides the source for [K-9 Mail's website](https://k9mail.app).

It is a combination of Markdown, HTML, CSS which is rendered by [Jekyll](https://jekyllrb.com/).


## Building the site

Use the Ruby version in [`.ruby-version`](.ruby-version) and the Bundler version
listed under `BUNDLED WITH` in [`Gemfile.lock`](Gemfile.lock). Native gems need
a compiler. On Windows, use RubyInstaller with an up-to-date MSYS2 Devkit.

Install the bundle and start the preview server from the repository root.

```sh
bundle install
bundle exec jekyll serve
```

Then open http://localhost:4000/ in your browser.

## Running checks

Set `JEKYLL_ENV` to `production` and `BUNDLE_FROZEN` to `true` to match CI.
Run these commands after installing the bundle.

```sh
bundle exec ruby build_scripts/test_update_team.rb
bundle exec jekyll build --strict_front_matter
bundle exec ruby build_scripts/check_site.rb
bundle exec bundle-audit check --update
```

The site checker reads `_site` locally. It checks internal links, anchors,
headings, menu targets, image dimensions and alt text. It also checks for
external resources, validates page metadata and redirects, and compares
the sitemap with indexable pages. It checks the Atom feed and Microsoft
identity association. The advisory check
downloads the Ruby Advisory Database. The workflow only builds and checks the
site. Publishing is managed separately.

GitHub Pages pins Jekyll and its supported plugins. Update the `github-pages`
bundle together and commit the resulting lockfile. Dependabot checks gems and
GitHub Actions weekly.

## Editing the site

- Use `layout: page` with a title and description for standard pages. Write
  prose in Markdown. Use `body_class: prose` for a narrower reading column.
- Edit navigation, features, downloads and community links in
  `_data/`.
- The hero shows the [official Android inbox screenshot](https://github.com/thunderbird/thunderbird-android/blob/K9MAIL_26_1/app-metadata/com.fsck.k9/en-US/images/phoneScreenshots/7.png)
  from K-9 Mail 26.1. Local WebP copies are 720 and 1080 pixels wide. The device
  frame in `_sass/_phone.scss` shows only the app screen. Keep the upstream
  [license and notice](assets/img/k9-mail/) alongside the image.
- Shared markup lives in `_includes/`. The default layout provides the header,
  metadata, main landmark and footer. The blog archive groups posts by year.
- Edit shared styles in `_sass/`. Jekyll compiles them through `assets/css/main.scss`.
  The mobile menu uses the HTML Popover API and feature expansion uses `details`.
  Contribute uses JavaScript to highlight the current section. Posts with image
  links load the image viewer's own stylesheet and script.
- Serve all runtime assets from this site. The content security policy blocks
  third-party resources. Links to external sites are fine.
- The Latin variable fonts ship with their licenses. [Manrope](assets/fonts/manrope/LICENSE.txt)
  comes from `@fontsource-variable/manrope` 5.3.2 and
  [JetBrains Mono](assets/fonts/jetbrains-mono/LICENSE.txt) from
  `@fontsource-variable/jetbrains-mono` 5.3.1. The browser loads the latter
  only for code and other monospaced text.

## Updating the Team page

The [Update Team page workflow](.github/workflows/update-team.yml) runs on the
first of each month at 07:17 UTC. You can also run it from Actions on the default
branch. When `_data/team.yml` changes, the workflow opens or updates a single
pull request on `automation/update-team`. Review the credits before merging.
The repository must allow GitHub Actions to create pull requests under
**Settings → Actions → General → Workflow permissions**.

With [GitHub CLI](https://cli.github.com/) signed in, run the following from
the repository root and review the generated diff.

```sh
bundle exec ruby build_scripts/update_team.rb
git diff -- _data/team.yml
```

The script reads all pages of GitHub contributors for the Android repository
in `_config.yml`. It skips bots, keeps curated roles first and sorts the other
credits alphabetically. Commit the generated `_data/team.yml` so Jekyll can
render the page without contacting GitHub.

Edit [build_scripts/team.yml](build_scripts/team.yml) for project roles
(`groups`), historical or non-code credits (`additional`) and service accounts
(`exclude`). Map an old handle directly to its current login in `aliases` and
set preferred display names in `names`. Use lowercase keys for both mappings.
Rerun the script after editing these settings.

## Updating the privacy notice

Run `python3 build_scripts/downloadlegal.py` to replace `privacy.md` with the
upstream notice adapted for K-9 Mail. The script uses only the Python standard
library. Review the diff before committing it.


## Writing a blog post

Add a dated Markdown file to `_posts/` with a title, description, date, author
and an `image` mapping with `path` and `alt`. The default post layout expects
a 512 × 512 PNG for sharing. Override the width and height in the mapping
if the image is a different size.

The archive uses the optional `thumbnail` path, falling back to `image.path`.
Use a 256 × 256 WebP in `assets/img/posts/thumbnails/` for a square cover.
Keep the main subject and any date or version readable at small sizes.

```yaml
thumbnail: /assets/img/posts/thumbnails/2023-09.webp
image:
  path: /assets/img/posts/2023-09.png
  alt: K-9 Mail, September 2023
```

Give inline images descriptive alt text and dimensions. For example,
`![Inbox](/assets/img/posts/inbox.png){: .float-right width="300" height="533" loading="lazy"}`.
Use `.float-left` or `.float-right` to wrap text on larger screens.

To include a photo or chart in the post’s viewer, link it to the local original
and add `.image-link` to the link. Put float classes on the link too.

```markdown
[![Inbox](/assets/img/posts/inbox.png){: width="300" height="533" loading="lazy"}](/assets/img/posts/inbox.png){: .image-link .float-right}
```

The viewer uses the image’s alt text or the caption referenced by the link’s
`aria-labelledby`. The links still work without JavaScript.

For screenshots that open at full resolution, use the shared include.

```liquid
{% include screenshot.html file="5-800-screenshot1" width=150 height=266 alt="K-9 Mail navigation drawer" %}
```

Place the original `.png`, a `-thumbnail.png` at the displayed size and a
double-width `@2x.webp` in `assets/img/posts/`. Set `priority=true` for a
prominent screenshot at the top of a post.
