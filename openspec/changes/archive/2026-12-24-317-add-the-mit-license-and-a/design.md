# Design

## Decisions

- **Use the MIT license.** The related repositories infra, devtools and devcontainer-features have it.
- **Keep the workflow sections in `README.md`.** Comments of the workflows and other repositories refer to these headings.
- **Use `lint.yml` for the minimal call.** It needs no input and one read permission.

## Rejected alternatives

- **Move each workflow section to a page in `docs/`.** The move breaks links of other repositories, and the new first screen already gives a reader the overview.
- **Add a license question to the Copier template.** This changes the template for its consumers, so it is a separate item.
