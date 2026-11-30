# How to contribute

There are two ways to help with the web application of Fierabras CMMS: using the issue tracker and changing the code.

## Using the issue tracker

Use the [issue tracker of this repository](https://github.com/fierabras/fierabras-cmms/issues) to report bugs, suggest
features and ask questions. Report vulnerabilities privately, as the [security policy](../Security.md) says.

Before working on a bug or a feature, say so in its issue.

## Changing the code

1. Fork [this repository](https://github.com/fierabras/fierabras-cmms) and create a branch from `fierabras-main`.
2. Make a small change, limited to one subject, with the style of the files that you change. The application uses a
   React template; its own pages are in `src/content/own`.
3. Put the texts in `src/i18n/translations/` (English and Spanish), not in the components.
4. Check that `npm run build` ends without errors.
5. Write the commit messages in English, with [Conventional Commits](https://www.conventionalcommits.org/).
6. Open a pull request to `fierabras-main` of this repository. Changes are not sent to the original project.

## License

Contributions are accepted under the [GNU Affero General Public License v3.0](../LICENSE) (AGPL-3.0-only), the license
of the project. Keep the existing copyright, license and attribution notices; see [NOTICE](../NOTICE.md).
