# Changelog

## [0.32.0](https://github.com/dan-petty/github-workflows/compare/v0.31.1...v0.32.0) (2026-12-31)


### Features

* **rerun:** start failed jobs of a push to the default branch ([#381](https://github.com/dan-petty/github-workflows/issues/381)) ([d16dd4e](https://github.com/dan-petty/github-workflows/commit/d16dd4ec40709d768b68562eeafa941f11280d18))

## [0.31.1](https://github.com/dan-petty/github-workflows/compare/v0.31.0...v0.31.1) (2026-12-31)


### Bug Fixes

* read a log with colors and wait for a registry ([#378](https://github.com/dan-petty/github-workflows/issues/378)) ([4986ca2](https://github.com/dan-petty/github-workflows/commit/4986ca261f1c05fe2db360328b667fb1a266b714))

## [0.31.0](https://github.com/dan-petty/github-workflows/compare/v0.30.0...v0.31.0) (2026-12-31)


### Features

* **ci:** keep the Trivy databases in the cache of a repository ([#374](https://github.com/dan-petty/github-workflows/issues/374)) ([4834bd7](https://github.com/dan-petty/github-workflows/commit/4834bd71dd0d7ec8bc15523d525ce27c0768d267))

## [0.30.0](https://github.com/dan-petty/github-workflows/compare/v0.29.0...v0.30.0) (2026-12-30)


### Features

* **ci:** run a temporary failure of a check again ([#371](https://github.com/dan-petty/github-workflows/issues/371)) ([2e56c4d](https://github.com/dan-petty/github-workflows/commit/2e56c4d26884a471b1a37ecde3c7db1710267a44))

## [0.29.0](https://github.com/dan-petty/github-workflows/compare/v0.28.7...v0.29.0) (2026-12-30)


### Features

* **ci:** add a workflow that creates an issue from a file ([#366](https://github.com/dan-petty/github-workflows/issues/366)) ([9295a79](https://github.com/dan-petty/github-workflows/commit/9295a794ee966a7fc847a75fc822c24298efdc20))

## [0.28.7](https://github.com/dan-petty/github-workflows/compare/v0.28.6...v0.28.7) (2026-12-28)


### Bug Fixes

* **deps:** update dan-petty/devtools Docker tag to v1.20.3 ([#363](https://github.com/dan-petty/github-workflows/issues/363)) ([7cddb0a](https://github.com/dan-petty/github-workflows/commit/7cddb0abab6c7d4b955b6d9564c8e47f87fa650a))

## [0.28.6](https://github.com/dan-petty/github-workflows/compare/v0.28.5...v0.28.6) (2026-12-28)


### Bug Fixes

* **deps:** update dan-petty/devtools Docker tag to v1.20.2 ([#361](https://github.com/dan-petty/github-workflows/issues/361)) ([aa8e517](https://github.com/dan-petty/github-workflows/commit/aa8e5175ba14a5fa68320741838dd06ca512eb14))

## [0.28.5](https://github.com/dan-petty/github-workflows/compare/v0.28.4...v0.28.5) (2026-12-28)


### Bug Fixes

* **deps:** update dan-petty/devtools Docker tag to v1.20.1 ([#359](https://github.com/dan-petty/github-workflows/issues/359)) ([a553670](https://github.com/dan-petty/github-workflows/commit/a553670c157ae5c95b9bc1f495567dfbdbf6c24d))

## [0.28.4](https://github.com/dan-petty/github-workflows/compare/v0.28.3...v0.28.4) (2026-12-28)


### Bug Fixes

* **k8s:** read the kubeconform schemas from the devtools image ([#357](https://github.com/dan-petty/github-workflows/issues/357)) ([85f232e](https://github.com/dan-petty/github-workflows/commit/85f232e8b1e8cd760781a39f0b38914fdad7f7d8)), refs [#354](https://github.com/dan-petty/github-workflows/issues/354)

## [0.28.3](https://github.com/dan-petty/github-workflows/compare/v0.28.2...v0.28.3) (2026-12-28)


### Bug Fixes

* **deps:** update dan-petty/devtools Docker tag to v1.19.10 ([#355](https://github.com/dan-petty/github-workflows/issues/355)) ([016604d](https://github.com/dan-petty/github-workflows/commit/016604db5dc6952c3276983ec8c0399f0e6ad498))

## [0.28.2](https://github.com/dan-petty/github-workflows/compare/v0.28.1...v0.28.2) (2026-12-28)


### Bug Fixes

* **deps:** update dan-petty/devtools Docker tag to v1.19.9 ([#352](https://github.com/dan-petty/github-workflows/issues/352)) ([3506c52](https://github.com/dan-petty/github-workflows/commit/3506c52aae8c5d0b73ba63f6142bab2b9dac275d))

## [0.28.1](https://github.com/dan-petty/github-workflows/compare/v0.28.0...v0.28.1) (2026-12-27)


### Bug Fixes

* **ci:** keep the Ansible collections between runs ([#350](https://github.com/dan-petty/github-workflows/issues/350)) ([29c2937](https://github.com/dan-petty/github-workflows/commit/29c2937bc1e2b85c097b1cc1cf8a27264776f49a)), refs [#349](https://github.com/dan-petty/github-workflows/issues/349)

## [0.28.0](https://github.com/dan-petty/github-workflows/compare/v0.27.2...v0.28.0) (2026-12-26)


### ⚠ BREAKING CHANGES

* the template renders no `github/repository.yaml` and asks no question `required_checks` or `code_coverage`. `devops repos onboard` needs devops-cli 0.430.0 or later for a release with this change. Set the required checks of a repository in its OpenTofu root.

### Code Refactoring

* delete the GitHub settings files and their questions ([#343](https://github.com/dan-petty/github-workflows/issues/343)) ([9ac25d1](https://github.com/dan-petty/github-workflows/commit/9ac25d1ce10cb7ddfc0173a51d6a2956de3aa628)), refs [#11](https://github.com/dan-petty/github-workflows/issues/11)

## [0.27.2](https://github.com/dan-petty/github-workflows/compare/v0.27.1...v0.27.2) (2026-12-26)


### Bug Fixes

* **renovate:** leave the pin of pages.yml to the copier update ([#346](https://github.com/dan-petty/github-workflows/issues/346)) ([670454a](https://github.com/dan-petty/github-workflows/commit/670454a8088f1d4c24d0dc0499f74ce798e6c41c)), refs [#344](https://github.com/dan-petty/github-workflows/issues/344)

## [0.27.1](https://github.com/dan-petty/github-workflows/compare/v0.27.0...v0.27.1) (2026-12-25)


### Bug Fixes

* **release:** name the present writer of each release credential ([#341](https://github.com/dan-petty/github-workflows/issues/341)) ([f345fc9](https://github.com/dan-petty/github-workflows/commit/f345fc9ac2897b80a9e41f531544920fca7989b7)), refs [#340](https://github.com/dan-petty/github-workflows/issues/340)

## [0.27.0](https://github.com/dan-petty/github-workflows/compare/v0.26.2...v0.27.0) (2026-12-25)


### Features

* **ci:** commit generated files to a pull request ([#338](https://github.com/dan-petty/github-workflows/issues/338)) ([848bda6](https://github.com/dan-petty/github-workflows/commit/848bda6933b35798493e0b8e9339b8068fd48a33))

## [0.26.2](https://github.com/dan-petty/github-workflows/compare/v0.26.1...v0.26.2) (2026-12-25)


### Bug Fixes

* **deps:** hold a PostgreSQL major for an approval ([#333](https://github.com/dan-petty/github-workflows/issues/333)) ([7bdaade](https://github.com/dan-petty/github-workflows/commit/7bdaade2f3dd62e6e6c1307256d516b32b3cf377))
* **deps:** shorten the Renovate titles that the check refused ([#329](https://github.com/dan-petty/github-workflows/issues/329)) ([5dc8f46](https://github.com/dan-petty/github-workflows/commit/5dc8f463856cf60a14f7b4767f77b7f0b669610b))

## [0.26.1](https://github.com/dan-petty/github-workflows/compare/v0.26.0...v0.26.1) (2026-12-25)


### Bug Fixes

* **ci:** keep the kubeconform schemas between runs ([#321](https://github.com/dan-petty/github-workflows/issues/321)) ([4d9de50](https://github.com/dan-petty/github-workflows/commit/4d9de507c63400afc52a7325dd7045a2dad894e4))
* **deps:** open green Python updates in a busy repository ([#331](https://github.com/dan-petty/github-workflows/issues/331)) ([e3435fc](https://github.com/dan-petty/github-workflows/commit/e3435fc1080b68c5c9dad9165a77dc8c998e61a7))

## [0.26.0](https://github.com/dan-petty/github-workflows/compare/v0.25.0...v0.26.0) (2026-12-25)


### Features

* **copier:** ask for the folder of a static Pages site ([#323](https://github.com/dan-petty/github-workflows/issues/323)) ([a0f1250](https://github.com/dan-petty/github-workflows/commit/a0f1250e46edaca6da515f1a09ea5c0f60655931)), refs [#319](https://github.com/dan-petty/github-workflows/issues/319)

## [0.25.0](https://github.com/dan-petty/github-workflows/compare/v0.24.0...v0.25.0) (2026-12-24)


### Features

* **ci:** let opentofu.yml run with no container ([#322](https://github.com/dan-petty/github-workflows/issues/322)) ([293f489](https://github.com/dan-petty/github-workflows/commit/293f48912c89795b095ca35aca2c09c6f8dc5ab1)), refs [#279](https://github.com/dan-petty/github-workflows/issues/279)

## [0.24.0](https://github.com/dan-petty/github-workflows/compare/v0.23.0...v0.24.0) (2026-12-24)


### Features

* **pages:** publish a static site of the caller ([#315](https://github.com/dan-petty/github-workflows/issues/315)) ([b06811c](https://github.com/dan-petty/github-workflows/commit/b06811c9f820c48c05e4195b612d555b81db4160)), refs [#314](https://github.com/dan-petty/github-workflows/issues/314)

## [0.23.0](https://github.com/dan-petty/github-workflows/compare/v0.22.16...v0.23.0) (2026-12-23)


### Features

* **k8s:** let a caller select the image of its repository checks ([#312](https://github.com/dan-petty/github-workflows/issues/312)) ([3be99c3](https://github.com/dan-petty/github-workflows/commit/3be99c3e7ffc107aec20a907631c68f23d53b820))

## [0.22.16](https://github.com/dan-petty/github-workflows/compare/v0.22.15...v0.22.16) (2026-12-21)


### Bug Fixes

* **deps:** update dan-petty/devtools Docker tag to v1.17.1 ([#308](https://github.com/dan-petty/github-workflows/issues/308)) ([0746f39](https://github.com/dan-petty/github-workflows/commit/0746f39289488073ddd85fd917e927e38ac44379))

## [0.22.15](https://github.com/dan-petty/github-workflows/compare/v0.22.14...v0.22.15) (2026-12-21)


### Bug Fixes

* **deps:** update dan-petty/devtools Docker tag to v1.17.0 ([#306](https://github.com/dan-petty/github-workflows/issues/306)) ([bd79edc](https://github.com/dan-petty/github-workflows/commit/bd79edcf05a74d23209e66d9f5a1b3c9a85dc1e0))

## [0.22.14](https://github.com/dan-petty/github-workflows/compare/v0.22.13...v0.22.14) (2026-12-21)


### Bug Fixes

* **deps:** update dan-petty/devtools Docker tag to v1.16.19 ([#304](https://github.com/dan-petty/github-workflows/issues/304)) ([6d0e272](https://github.com/dan-petty/github-workflows/commit/6d0e272bf109da03cf12c4325375161acc6b2226))

## [0.22.13](https://github.com/dan-petty/github-workflows/compare/v0.22.12...v0.22.13) (2026-12-21)


### Bug Fixes

* **deps:** update dan-petty/devtools Docker digest to bfce0fc ([#302](https://github.com/dan-petty/github-workflows/issues/302)) ([8a615ea](https://github.com/dan-petty/github-workflows/commit/8a615ea3fa8c90bb2b8db22d74639c86d13dbc59))

## [0.22.12](https://github.com/dan-petty/github-workflows/compare/v0.22.11...v0.22.12) (2026-12-21)


### Bug Fixes

* **template:** keep caller files under the yamllint line limit ([#300](https://github.com/dan-petty/github-workflows/issues/300)) ([08c5ce7](https://github.com/dan-petty/github-workflows/commit/08c5ce766994cf18cf1f9665b6819da3517ae287)), refs [#299](https://github.com/dan-petty/github-workflows/issues/299)

## [0.22.11](https://github.com/dan-petty/github-workflows/compare/v0.22.10...v0.22.11) (2026-12-21)


### Bug Fixes

* **deps:** update dan-petty/devtools Docker tag to v1.16.18 ([#297](https://github.com/dan-petty/github-workflows/issues/297)) ([f6236f3](https://github.com/dan-petty/github-workflows/commit/f6236f39d1555505e9483a37ac6b015e2fb37d34))

## [0.22.10](https://github.com/dan-petty/github-workflows/compare/v0.22.9...v0.22.10) (2026-12-21)


### Bug Fixes

* **template:** keep caller files in the copier update base ([#295](https://github.com/dan-petty/github-workflows/issues/295)) ([c0eed42](https://github.com/dan-petty/github-workflows/commit/c0eed42e78afcb4910b88b008cabb98478884d86)), refs [#294](https://github.com/dan-petty/github-workflows/issues/294)

## [0.22.9](https://github.com/dan-petty/github-workflows/compare/v0.22.8...v0.22.9) (2026-12-21)


### Bug Fixes

* **deps:** update dan-petty/devtools Docker tag to v1.16.17 ([#292](https://github.com/dan-petty/github-workflows/issues/292)) ([7c5a604](https://github.com/dan-petty/github-workflows/commit/7c5a60424e04a2423a1724e0342629f889ab7feb))

## [0.22.8](https://github.com/dan-petty/github-workflows/compare/v0.22.7...v0.22.8) (2026-12-18)


### Bug Fixes

* **deps:** update googleapis/release-please-action to v5.0.4 ([#290](https://github.com/dan-petty/github-workflows/issues/290)) ([272f01f](https://github.com/dan-petty/github-workflows/commit/272f01f22fe1d05d87a028dd32edaa25072e966f))

## [0.22.7](https://github.com/dan-petty/github-workflows/compare/v0.22.6...v0.22.7) (2026-12-18)


### Bug Fixes

* **deps:** update actions/create-github-app-token to v3.5.0 ([#288](https://github.com/dan-petty/github-workflows/issues/288)) ([7d96fb3](https://github.com/dan-petty/github-workflows/commit/7d96fb35978413ae7a277dca034938eb82085a68))

## [0.22.6](https://github.com/dan-petty/github-workflows/compare/v0.22.5...v0.22.6) (2026-12-18)


### Bug Fixes

* let a caller select the severity that fails trivy ([#284](https://github.com/dan-petty/github-workflows/issues/284)) ([980a0fa](https://github.com/dan-petty/github-workflows/commit/980a0fa6d2681ce64a05c8dd84df00758800ef33))

## [0.22.5](https://github.com/dan-petty/github-workflows/compare/v0.22.4...v0.22.5) (2026-12-17)


### Bug Fixes

* **image:** load the built images with no tar copy ([#285](https://github.com/dan-petty/github-workflows/issues/285)) ([b3b5d43](https://github.com/dan-petty/github-workflows/commit/b3b5d4370d61ad4417df66ed16987643dd74a5c6))

## [0.22.4](https://github.com/dan-petty/github-workflows/compare/v0.22.3...v0.22.4) (2026-12-17)


### Bug Fixes

* **deps:** update actions/upload-pages-artifact to v5.0.1 ([#280](https://github.com/dan-petty/github-workflows/issues/280)) ([bec3d67](https://github.com/dan-petty/github-workflows/commit/bec3d67aacdb6be863af4da36b276ad6b4e8a763))

## [0.22.3](https://github.com/dan-petty/github-workflows/compare/v0.22.2...v0.22.3) (2026-12-16)


### Bug Fixes

* **image:** let a caller select the severity that fails a scan ([#276](https://github.com/dan-petty/github-workflows/issues/276)) ([ab7d0c0](https://github.com/dan-petty/github-workflows/commit/ab7d0c03e46b56d145b0e87fc34df8ccca908c9d))

## [0.22.2](https://github.com/dan-petty/github-workflows/compare/v0.22.1...v0.22.2) (2026-12-16)


### Bug Fixes

* **image:** scan several targets without a Trivy cache lock ([#273](https://github.com/dan-petty/github-workflows/issues/273)) ([44da465](https://github.com/dan-petty/github-workflows/commit/44da465da952557771f1e2da6aa0b47fad03942e))

## [0.22.1](https://github.com/dan-petty/github-workflows/compare/v0.22.0...v0.22.1) (2026-12-16)


### Bug Fixes

* **image:** add --config /dev/null, --scanners vuln, --ignore-unfixed ([#270](https://github.com/dan-petty/github-workflows/issues/270)) ([2f2c0bd](https://github.com/dan-petty/github-workflows/commit/2f2c0bdf40ba71015bffc4e18e5f6450cb9d7f58))

## [0.22.0](https://github.com/dan-petty/github-workflows/compare/v0.21.0...v0.22.0) (2026-12-15)


### Features

* **template:** add optional pages.yml workflow and self-caller ([#267](https://github.com/dan-petty/github-workflows/issues/267)) ([9aadc95](https://github.com/dan-petty/github-workflows/commit/9aadc95dd6a4e2f215dc530306a83c4f7a7544fc)), refs [#266](https://github.com/dan-petty/github-workflows/issues/266)

## [0.21.0](https://github.com/dan-petty/github-workflows/compare/v0.20.4...v0.21.0) (2026-12-15)


### Features

* **workflows:** add reusable Vue/Hummingbird Pages workflow ([#264](https://github.com/dan-petty/github-workflows/issues/264)) ([df59678](https://github.com/dan-petty/github-workflows/commit/df596788fb6eef1b935cb1af6fc4590f0e41395a))

## [0.20.4](https://github.com/dan-petty/github-workflows/compare/v0.20.3...v0.20.4) (2026-12-14)


### Bug Fixes

* **deps:** update dan-petty/devtools Docker tag to v1.14.6 ([#261](https://github.com/dan-petty/github-workflows/issues/261)) ([404db6e](https://github.com/dan-petty/github-workflows/commit/404db6e752db8fb74aaf8985739bbb9d0fc9337a))

## [0.20.3](https://github.com/dan-petty/github-workflows/compare/v0.20.2...v0.20.3) (2026-12-14)


### Bug Fixes

* **deps:** update dan-petty/devtools Docker tag to v1.14.5 ([#259](https://github.com/dan-petty/github-workflows/issues/259)) ([00dbfe8](https://github.com/dan-petty/github-workflows/commit/00dbfe80bbfe10d8ddbe2017e7408997147c6aa0))

## [0.20.2](https://github.com/dan-petty/github-workflows/compare/v0.20.1...v0.20.2) (2026-12-14)


### Bug Fixes

* **deps:** update github/codeql-action to v4.39.7 ([#257](https://github.com/dan-petty/github-workflows/issues/257)) ([46447ed](https://github.com/dan-petty/github-workflows/commit/46447ed55d41ad008e2ee475040fda1ef2787eae))

## [0.20.1](https://github.com/dan-petty/github-workflows/compare/v0.20.0...v0.20.1) (2026-12-14)


### Bug Fixes

* **deps:** update googleapis/release-please-action to v5.0.3 ([#255](https://github.com/dan-petty/github-workflows/issues/255)) ([4f15cab](https://github.com/dan-petty/github-workflows/commit/4f15cab2d5d4560ea08cb1400648e8e0a5a80798))

## [0.20.0](https://github.com/dan-petty/github-workflows/compare/v0.19.1...v0.20.0) (2026-12-14)


### Features

* **ci:** add container input to template reusable workflows ([#253](https://github.com/dan-petty/github-workflows/issues/253)) ([1c0927e](https://github.com/dan-petty/github-workflows/commit/1c0927e306b6ec08e9a5e83f6e3ca4fb92f18583))

## [0.19.1](https://github.com/dan-petty/github-workflows/compare/v0.19.0...v0.19.1) (2026-12-14)


### Bug Fixes

* **deps:** update dan-petty/devtools Docker tag to v1.14.4 ([#250](https://github.com/dan-petty/github-workflows/issues/250)) ([fb3491b](https://github.com/dan-petty/github-workflows/commit/fb3491bcb8939776f9e6695a79e33cd75e6d36fc))

## [0.19.0](https://github.com/dan-petty/github-workflows/compare/v0.18.2...v0.19.0) (2026-12-14)


### Features

* **ci:** configure template guard and pre-commit workflows ([#248](https://github.com/dan-petty/github-workflows/issues/248)) ([dc082b7](https://github.com/dan-petty/github-workflows/commit/dc082b76b9335f5c54211f33ba02c264b056a08c))

## [0.18.2](https://github.com/dan-petty/github-workflows/compare/v0.18.1...v0.18.2) (2026-12-14)


### Bug Fixes

* **deps:** update dan-petty/devtools Docker tag to v1.14.3 ([#245](https://github.com/dan-petty/github-workflows/issues/245)) ([c26df8c](https://github.com/dan-petty/github-workflows/commit/c26df8c6b6f9b21dac22a644a7375f9818f85760))

## [0.18.1](https://github.com/dan-petty/github-workflows/compare/v0.18.0...v0.18.1) (2026-12-14)


### Bug Fixes

* **deps:** update dan-petty/devtools Docker tag to v1.14.2 ([#243](https://github.com/dan-petty/github-workflows/issues/243)) ([a6b6628](https://github.com/dan-petty/github-workflows/commit/a6b66280038ce97bf658b1823c8146c559b73a28))

## [0.18.0](https://github.com/dan-petty/github-workflows/compare/v0.17.3...v0.18.0) (2026-12-14)


### ⚠ BREAKING CHANGES

* **ci:** `pr-title.yml` declares no input `scopes`, and its job needs `contents: read` instead of `pull-requests: read`. A caller drops `scopes` and grants `contents: read`. `copier update` writes the new caller.

### Features

* **ci:** add git hygiene hooks to the repository template ([#237](https://github.com/dan-petty/github-workflows/issues/237)) ([51edc30](https://github.com/dan-petty/github-workflows/commit/51edc3097e29cf6f1286d966a3a67b7ff422b754))

## [0.17.3](https://github.com/dan-petty/github-workflows/compare/v0.17.2...v0.17.3) (2026-12-14)


### Bug Fixes

* **deps:** update dan-petty/devtools Docker tag to v1.14.1 ([#240](https://github.com/dan-petty/github-workflows/issues/240)) ([9c613b7](https://github.com/dan-petty/github-workflows/commit/9c613b7742d7a403799f80c434d00b52c91498cc))

## [0.17.2](https://github.com/dan-petty/github-workflows/compare/v0.17.1...v0.17.2) (2026-12-13)


### Bug Fixes

* **deps:** update suzuki-shunsuke/github-action-renovate-config-validator to v2.5.0 ([#218](https://github.com/dan-petty/github-workflows/issues/218)) ([d1748f3](https://github.com/dan-petty/github-workflows/commit/d1748f3b03aada78fb694a8c2d7f63af0556188f))

## [0.17.1](https://github.com/dan-petty/github-workflows/compare/v0.17.0...v0.17.1) (2026-12-13)


### Bug Fixes

* **deps:** update dan-petty/devtools Docker tag to v1.14.0 ([#235](https://github.com/dan-petty/github-workflows/issues/235)) ([91cf1ef](https://github.com/dan-petty/github-workflows/commit/91cf1efa0424adf6ffb0c1763ae6fa17f18c4a76))

## [0.17.0](https://github.com/dan-petty/github-workflows/compare/v0.16.0...v0.17.0) (2026-12-13)


### Features

* **ci:** add the reusable workflow labels.yml ([#232](https://github.com/dan-petty/github-workflows/issues/232)) ([0bb48fc](https://github.com/dan-petty/github-workflows/commit/0bb48fcf7265cc972d97c545a41e2860d3fdbb12)), closes [#165](https://github.com/dan-petty/github-workflows/issues/165)

## [0.16.0](https://github.com/dan-petty/github-workflows/compare/v0.15.0...v0.16.0) (2026-12-13)


### Features

* **ci:** add a reusable Python distribution workflow ([#228](https://github.com/dan-petty/github-workflows/issues/228)) ([1609a89](https://github.com/dan-petty/github-workflows/commit/1609a896ec255ba0520bdb396047651aaa3d2a0c)), closes [#171](https://github.com/dan-petty/github-workflows/issues/171)

## [0.15.0](https://github.com/dan-petty/github-workflows/compare/v0.14.0...v0.15.0) (2026-12-13)


### Features

* **ci:** add a reusable container image check workflow ([#222](https://github.com/dan-petty/github-workflows/issues/222)) ([28d83ac](https://github.com/dan-petty/github-workflows/commit/28d83ac1282747336f4d753b67f80c4a35fba520))
* **ci:** check rules of rendered PrometheusRules and rule ConfigMaps ([#223](https://github.com/dan-petty/github-workflows/issues/223)) ([77996ac](https://github.com/dan-petty/github-workflows/commit/77996ac8b954e34b464e5be60360df19923d3660))
* **main:** publish due advisories after a release ([#226](https://github.com/dan-petty/github-workflows/issues/226)) ([16e3123](https://github.com/dan-petty/github-workflows/commit/16e312312012d1a276ba8d6bcb5cdac727fdd782))
* render a .gitignore in the repository template ([#230](https://github.com/dan-petty/github-workflows/issues/230)) ([1affdbc](https://github.com/dan-petty/github-workflows/commit/1affdbc665c85ab119443e9f7d5fb31b6447bd18)), closes [#54](https://github.com/dan-petty/github-workflows/issues/54)

## [0.14.0](https://github.com/dan-petty/github-workflows/compare/v0.13.1...v0.14.0) (2026-12-13)


### Features

* **ci:** add a reusable GHCR retention workflow ([#221](https://github.com/dan-petty/github-workflows/issues/221)) ([b5b4366](https://github.com/dan-petty/github-workflows/commit/b5b4366c32695310a734b590c73ea8eaa9a7330f)), closes [#167](https://github.com/dan-petty/github-workflows/issues/167)

## [0.13.1](https://github.com/dan-petty/github-workflows/compare/v0.13.0...v0.13.1) (2026-12-13)


### Bug Fixes

* **deps:** update dan-petty/devtools Docker tag to v1.13.7 ([#217](https://github.com/dan-petty/github-workflows/issues/217)) ([a4ce302](https://github.com/dan-petty/github-workflows/commit/a4ce3023d2376e788b2dd0df93a4d7413d11ed4b))

## [0.13.0](https://github.com/dan-petty/github-workflows/compare/v0.12.0...v0.13.0) (2026-12-12)


### Features

* **deps:** hold a Renovate Python update until uv can lock it ([#215](https://github.com/dan-petty/github-workflows/issues/215)) ([29ba392](https://github.com/dan-petty/github-workflows/commit/29ba392802d61f54b8fd813df61be2e303d6e8dd))

## [0.12.0](https://github.com/dan-petty/github-workflows/compare/v0.11.1...v0.12.0) (2026-12-10)


### Features

* **deps:** enable GitHub auto-merge for all Renovate PRs ([#211](https://github.com/dan-petty/github-workflows/issues/211)) ([f2f333d](https://github.com/dan-petty/github-workflows/commit/f2f333d3c95e14c3c8549f781b6cfcf41526d825))

## [0.11.1](https://github.com/dan-petty/github-workflows/compare/v0.11.0...v0.11.1) (2026-12-10)


### Bug Fixes

* **deps:** update googleapis/release-please-action to v5.0.2 ([#209](https://github.com/dan-petty/github-workflows/issues/209)) ([c908be7](https://github.com/dan-petty/github-workflows/commit/c908be721187a0867f720c01282e3ed85d54e981))

## [0.11.0](https://github.com/dan-petty/github-workflows/compare/v0.10.2...v0.11.0) (2026-12-09)


### Features

* **ci:** run a reusable job on a runner that is the devtools image ([#207](https://github.com/dan-petty/github-workflows/issues/207)) ([af509bd](https://github.com/dan-petty/github-workflows/commit/af509bd2f6adc5399fb1833d88cbf693544c6d1a)), closes [#206](https://github.com/dan-petty/github-workflows/issues/206)

## [0.10.2](https://github.com/dan-petty/github-workflows/compare/v0.10.1...v0.10.2) (2026-12-09)


### Bug Fixes

* **deps:** update dan-petty/devtools Docker tag to v1.11.3 ([#204](https://github.com/dan-petty/github-workflows/issues/204)) ([ceedb1a](https://github.com/dan-petty/github-workflows/commit/ceedb1a8c90bfe9ec9fe774cac915344d0f8c6df))

## [0.10.1](https://github.com/dan-petty/github-workflows/compare/v0.10.0...v0.10.1) (2026-12-08)


### Bug Fixes

* **deps:** update googleapis/release-please-action to v5.0.1 ([#202](https://github.com/dan-petty/github-workflows/issues/202)) ([6c0c2ba](https://github.com/dan-petty/github-workflows/commit/6c0c2ba6daaafb1853ecb912dfa7e0ef2a89e938))

## [0.10.0](https://github.com/dan-petty/github-workflows/compare/v0.9.0...v0.10.0) (2026-12-08)


### Features

* **ci:** support per-chart .kube-linter-exclude files ([#200](https://github.com/dan-petty/github-workflows/issues/200)) ([a2f151e](https://github.com/dan-petty/github-workflows/commit/a2f151ea411e1fd6a37a3d137b2718cac952fcb7))

## [0.9.0](https://github.com/dan-petty/github-workflows/compare/v0.8.22...v0.9.0) (2026-12-08)


### Features

* **ci:** host shared Renovate presets and batch devtools updates ([#197](https://github.com/dan-petty/github-workflows/issues/197)) ([3637d41](https://github.com/dan-petty/github-workflows/commit/3637d41646f56970c3f7261df281eeef77c35d71)), closes [#196](https://github.com/dan-petty/github-workflows/issues/196)

## [0.8.22](https://github.com/dan-petty/github-workflows/compare/v0.8.21...v0.8.22) (2026-12-08)


### Bug Fixes

* **ci:** device-path must not match Bash socket paths ([#189](https://github.com/dan-petty/github-workflows/issues/189)) ([6dcfd68](https://github.com/dan-petty/github-workflows/commit/6dcfd6868252704337851ab33d4f5f2862e829d4))
* **deps:** update dan-petty/devtools Docker digest to f92681f ([#194](https://github.com/dan-petty/github-workflows/issues/194)) ([d9a7b51](https://github.com/dan-petty/github-workflows/commit/d9a7b512d06624bb6bca91b6e6000cc49ec17dda))

## [0.8.21](https://github.com/dan-petty/github-workflows/compare/v0.8.20...v0.8.21) (2026-12-08)


### Bug Fixes

* **ci:** local-network-name must not match code attributes ([f8c65d0](https://github.com/dan-petty/github-workflows/commit/f8c65d0cfd4815ef0c96dc614c55f9a507d1ac94))
* **ci:** local-network-name must not match code attributes ([#188](https://github.com/dan-petty/github-workflows/issues/188)) ([f8c65d0](https://github.com/dan-petty/github-workflows/commit/f8c65d0cfd4815ef0c96dc614c55f9a507d1ac94))

## [0.8.20](https://github.com/dan-petty/github-workflows/compare/v0.8.19...v0.8.20) (2026-12-07)


### Bug Fixes

* **ci:** correct the labels.yml comment about the PR title ([#181](https://github.com/dan-petty/github-workflows/issues/181)) ([dfa3d28](https://github.com/dan-petty/github-workflows/commit/dfa3d282b275009adb042f15ce3afa8d95c50a6d))
* **deps:** update dan-petty/devtools Docker tag to v1.10.12 ([#179](https://github.com/dan-petty/github-workflows/issues/179)) ([80f013d](https://github.com/dan-petty/github-workflows/commit/80f013d0dca713a18d0257149e199e9c3ae8154d))
* **deps:** update dan-petty/devtools Docker tag to v1.10.13 ([#190](https://github.com/dan-petty/github-workflows/issues/190)) ([3287f72](https://github.com/dan-petty/github-workflows/commit/3287f7241828cecccb9d6f7d59954c2ce8ea7ecd))
* **deps:** update dan-petty/devtools Docker tag to v1.10.14 ([#191](https://github.com/dan-petty/github-workflows/issues/191)) ([c6158af](https://github.com/dan-petty/github-workflows/commit/c6158af5bdd96431b115d93cca58c5481b483681))

## [0.8.19](https://github.com/dan-petty/github-workflows/compare/v0.8.18...v0.8.19) (2026-12-06)


### Bug Fixes

* **deps:** update dan-petty/devtools Docker digest to 0dcd580 ([#177](https://github.com/dan-petty/github-workflows/issues/177)) ([07c8739](https://github.com/dan-petty/github-workflows/commit/07c873951e0d10181a8f86bf9336ed80028b29f7))

## [0.8.18](https://github.com/dan-petty/github-workflows/compare/v0.8.17...v0.8.18) (2026-12-05)


### Bug Fixes

* **deps:** update dan-petty/devtools Docker tag to v1.10.11 ([#175](https://github.com/dan-petty/github-workflows/issues/175)) ([06edc07](https://github.com/dan-petty/github-workflows/commit/06edc07db1d4f8922e7783c128653e76b51145f5))

## [0.8.17](https://github.com/dan-petty/github-workflows/compare/v0.8.16...v0.8.17) (2026-12-05)


### Bug Fixes

* **ci:** keep auto-merge off on a held release pull request ([#173](https://github.com/dan-petty/github-workflows/issues/173)) ([38c177b](https://github.com/dan-petty/github-workflows/commit/38c177bc4903864183299f93a66bdefec8c042b3))

## [0.8.16](https://github.com/dan-petty/github-workflows/compare/v0.8.15...v0.8.16) (2026-12-04)


### Bug Fixes

* **deps:** update dan-petty/devtools Docker tag to v1.10.10 ([#170](https://github.com/dan-petty/github-workflows/issues/170)) ([b6f594a](https://github.com/dan-petty/github-workflows/commit/b6f594a37681df87d362e2bf88d03c2771d9de89))

## [0.8.15](https://github.com/dan-petty/github-workflows/compare/v0.8.14...v0.8.15) (2026-12-04)


### Bug Fixes

* **deps:** update dan-petty/devtools Docker digest to 6b82876 ([#163](https://github.com/dan-petty/github-workflows/issues/163)) ([5b62f66](https://github.com/dan-petty/github-workflows/commit/5b62f668b226163b5da6feedbc242685b9e2fb43))

## [0.8.14](https://github.com/dan-petty/github-workflows/compare/v0.8.13...v0.8.14) (2026-12-04)


### Bug Fixes

* **deps:** update dan-petty/devtools Docker tag to v1.10.7 ([#161](https://github.com/dan-petty/github-workflows/issues/161)) ([3ab7498](https://github.com/dan-petty/github-workflows/commit/3ab74989df09c5ddb528a24dcf0cb75b08e58aa8))

## [0.8.13](https://github.com/dan-petty/github-workflows/compare/v0.8.12...v0.8.13) (2026-12-03)


### Bug Fixes

* **deps:** update dan-petty/devtools Docker tag to v1.10.6 ([#157](https://github.com/dan-petty/github-workflows/issues/157)) ([48b87d0](https://github.com/dan-petty/github-workflows/commit/48b87d0a32b9d704a02991395865a7fb45a36674))

## [0.8.12](https://github.com/dan-petty/github-workflows/compare/v0.8.11...v0.8.12) (2026-12-03)


### Bug Fixes

* **ci:** add each chart repository and check chart digests ([#153](https://github.com/dan-petty/github-workflows/issues/153)) ([4081b73](https://github.com/dan-petty/github-workflows/commit/4081b73641106305361456f0d5607b7c95eef415))

## [0.8.11](https://github.com/dan-petty/github-workflows/compare/v0.8.10...v0.8.11) (2026-12-03)


### Bug Fixes

* **deps:** update dan-petty/devtools Docker tag to v1.10.5 ([#154](https://github.com/dan-petty/github-workflows/issues/154)) ([75528de](https://github.com/dan-petty/github-workflows/commit/75528de4c6275dbe3a21b6f93d03d8ed0c41a4a7))

## [0.8.10](https://github.com/dan-petty/github-workflows/compare/v0.8.9...v0.8.10) (2026-12-03)


### Bug Fixes

* **deps:** update dan-petty/devtools Docker tag to v1.10.4 ([#150](https://github.com/dan-petty/github-workflows/issues/150)) ([86cb6e6](https://github.com/dan-petty/github-workflows/commit/86cb6e6d3bff05519920db40701e3a98e571a479))

## [0.8.9](https://github.com/dan-petty/github-workflows/compare/v0.8.8...v0.8.9) (2026-12-03)


### Bug Fixes

* **deps:** update dan-petty/devtools Docker tag to v1.10.2 ([#148](https://github.com/dan-petty/github-workflows/issues/148)) ([1da5b8d](https://github.com/dan-petty/github-workflows/commit/1da5b8d3a3ff2c9b7dcf5eb62740e5e53a23bacf))

## [0.8.8](https://github.com/dan-petty/github-workflows/compare/v0.8.7...v0.8.8) (2026-12-03)


### Bug Fixes

* **deps:** update dan-petty/devtools Docker tag to v1.10.1 ([#146](https://github.com/dan-petty/github-workflows/issues/146)) ([9cf1d25](https://github.com/dan-petty/github-workflows/commit/9cf1d25448a53e2cd238e1e5ee3a1ce8efb78d93))

## [0.8.7](https://github.com/dan-petty/github-workflows/compare/v0.8.6...v0.8.7) (2026-12-03)


### Bug Fixes

* **deps:** update dan-petty/devtools Docker tag to v1.9.2 ([#126](https://github.com/dan-petty/github-workflows/issues/126)) ([d7a6dea](https://github.com/dan-petty/github-workflows/commit/d7a6deac3bc71558bfe5db1dd64c00ff5992b6b8))

## [0.8.6](https://github.com/dan-petty/github-workflows/compare/v0.8.5...v0.8.6) (2026-12-03)


### Bug Fixes

* **ci:** give the project steps of the instructions to agents ([#141](https://github.com/dan-petty/github-workflows/issues/141)) ([8df6f56](https://github.com/dan-petty/github-workflows/commit/8df6f5627fd5bf98cd8ebf04132a58e9f5a8b968)), closes [#140](https://github.com/dan-petty/github-workflows/issues/140)

## [0.8.5](https://github.com/dan-petty/github-workflows/compare/v0.8.4...v0.8.5) (2026-12-03)


### Bug Fixes

* **ci:** Read no default trivy ignore file of the caller ([#138](https://github.com/dan-petty/github-workflows/issues/138)) ([c935c45](https://github.com/dan-petty/github-workflows/commit/c935c456360815344920ec9cf35c1e8ad991dec3))

## [0.8.4](https://github.com/dan-petty/github-workflows/compare/v0.8.3...v0.8.4) (2026-12-03)


### Bug Fixes

* **ci:** Refuse a stored answer that the render rejects ([#136](https://github.com/dan-petty/github-workflows/issues/136)) ([d30ea0b](https://github.com/dan-petty/github-workflows/commit/d30ea0b0a06c7b1f9734e52b0c4cc1bdde82863b))

## [0.8.3](https://github.com/dan-petty/github-workflows/compare/v0.8.2...v0.8.3) (2026-12-03)


### Bug Fixes

* **deps:** update dan-petty/devtools Docker tag to v1.9.0 ([#133](https://github.com/dan-petty/github-workflows/issues/133)) ([89a617e](https://github.com/dan-petty/github-workflows/commit/89a617e91a02ed94986fa0351fd1a9c10d68522d))

## [0.8.2](https://github.com/dan-petty/github-workflows/compare/v0.8.1...v0.8.2) (2026-12-02)


### Bug Fixes

* **deps:** update dan-petty/devtools Docker tag to v1.8.0 ([#131](https://github.com/dan-petty/github-workflows/issues/131)) ([9b04320](https://github.com/dan-petty/github-workflows/commit/9b0432035c2a2fa042fc0176293e5f4afcd171a6))

## [0.8.1](https://github.com/dan-petty/github-workflows/compare/v0.8.0...v0.8.1) (2026-12-02)


### Bug Fixes

* **ci:** archive change 120 and fix stale comments ([#124](https://github.com/dan-petty/github-workflows/issues/124)) ([88cd31e](https://github.com/dan-petty/github-workflows/commit/88cd31e21903220df23c26efd7d449dc5b2f5679)), closes [#123](https://github.com/dan-petty/github-workflows/issues/123)

## [0.8.0](https://github.com/dan-petty/github-workflows/compare/v0.7.4...v0.8.0) (2026-12-02)


### ⚠ BREAKING CHANGES

* **ci:** use native kube-linter exclusion ([#121](https://github.com/dan-petty/github-workflows/issues/121))

### Code Refactoring

* **ci:** use native kube-linter exclusion ([#121](https://github.com/dan-petty/github-workflows/issues/121)) ([cc8d312](https://github.com/dan-petty/github-workflows/commit/cc8d3125696e8c471edcfd9cf1a357cf5b447847)), closes [#120](https://github.com/dan-petty/github-workflows/issues/120)

## [0.7.4](https://github.com/dan-petty/github-workflows/compare/v0.7.3...v0.7.4) (2026-12-02)


### Bug Fixes

* **deps:** update dan-petty/devtools Docker tag to v1.7.4 ([#117](https://github.com/dan-petty/github-workflows/issues/117)) ([900f4e9](https://github.com/dan-petty/github-workflows/commit/900f4e90eb94ed17e42053ac1555b8918f0e525c))

## [0.7.3](https://github.com/dan-petty/github-workflows/compare/v0.7.2...v0.7.3) (2026-12-02)


### Bug Fixes

* **deps:** unify Renovate branches for workflows and templates ([#114](https://github.com/dan-petty/github-workflows/issues/114)) ([0a79bad](https://github.com/dan-petty/github-workflows/commit/0a79bad81be5587c1db3a032c9e637454e6a235a))

## [0.7.2](https://github.com/dan-petty/github-workflows/compare/v0.7.1...v0.7.2) (2026-12-02)


### Bug Fixes

* **deps:** update dan-petty/devtools Docker tag to v1.7.3 ([#110](https://github.com/dan-petty/github-workflows/issues/110)) ([80123f2](https://github.com/dan-petty/github-workflows/commit/80123f22bcdc7544064ecfb5f1d932ddddd7f3d1))

## [0.7.1](https://github.com/dan-petty/github-workflows/compare/v0.7.0...v0.7.1) (2026-12-02)


### Bug Fixes

* **deps:** update dan-petty/devtools Docker digest to f2aab86 ([#108](https://github.com/dan-petty/github-workflows/issues/108)) ([82e403a](https://github.com/dan-petty/github-workflows/commit/82e403a2e5b0da2c6800f29d05688e9085b05d7c))

## [0.7.0](https://github.com/dan-petty/github-workflows/compare/v0.6.1...v0.7.0) (2026-12-02)


### Features

* **ci:** add inputs for collections and Renovate files ([#105](https://github.com/dan-petty/github-workflows/issues/105)) ([7b6a3db](https://github.com/dan-petty/github-workflows/commit/7b6a3dbc930c7d44ef7e48af54b83bd4eb350243)), closes [#104](https://github.com/dan-petty/github-workflows/issues/104)

## [0.6.1](https://github.com/dan-petty/github-workflows/compare/v0.6.0...v0.6.1) (2026-12-02)


### Bug Fixes

* **deps:** update dan-petty/devtools Docker tag to v1.7.2 ([#102](https://github.com/dan-petty/github-workflows/issues/102)) ([3dbc383](https://github.com/dan-petty/github-workflows/commit/3dbc383f921f2b65501ff4c8c7966bcb2fc344a0))

## [0.6.0](https://github.com/dan-petty/github-workflows/compare/v0.5.2...v0.6.0) (2026-12-02)


### ⚠ BREAKING CHANGES

* **ci:** run the workflows in the devtools image ([#98](https://github.com/dan-petty/github-workflows/issues/98))

### Features

* **ci:** add the job Repository checks to k8s-validate ([#87](https://github.com/dan-petty/github-workflows/issues/87)) ([78e0868](https://github.com/dan-petty/github-workflows/commit/78e08683b12635cf53926b0826dbe6d98161a357)), closes [#82](https://github.com/dan-petty/github-workflows/issues/82)
* **ci:** add the reusable workflow ansible.yml ([#84](https://github.com/dan-petty/github-workflows/issues/84)) ([13c4a6c](https://github.com/dan-petty/github-workflows/commit/13c4a6c841fc0f27b69e8e1722e94a8df801d349)), closes [#80](https://github.com/dan-petty/github-workflows/issues/80)
* **ci:** add the reusable workflows opentofu and changes ([#88](https://github.com/dan-petty/github-workflows/issues/88)) ([b4b6802](https://github.com/dan-petty/github-workflows/commit/b4b6802c343bb3a6a319c064cf7cc8df88f9d9d7)), closes [#81](https://github.com/dan-petty/github-workflows/issues/81)
* **ci:** lint YAML and the Renovate config in lint.yml ([#78](https://github.com/dan-petty/github-workflows/issues/78)) ([c729cae](https://github.com/dan-petty/github-workflows/commit/c729cae50739285f3cc76277e30fb195ebf27335)), closes [#76](https://github.com/dan-petty/github-workflows/issues/76)
* **ci:** run the workflows in the devtools image ([#98](https://github.com/dan-petty/github-workflows/issues/98)) ([f1a4953](https://github.com/dan-petty/github-workflows/commit/f1a4953d6ca0333bdac0c3e27d65fbe897ef5d53)), closes [#95](https://github.com/dan-petty/github-workflows/issues/95)
* **ci:** share the private-data guard as a workflow ([#77](https://github.com/dan-petty/github-workflows/issues/77)) ([875a59e](https://github.com/dan-petty/github-workflows/commit/875a59e579d4432e01c17d29e594ce64ee263877)), closes [#75](https://github.com/dan-petty/github-workflows/issues/75)


### Bug Fixes

* **deps:** update jdx/mise to v2026.12.0 ([#72](https://github.com/dan-petty/github-workflows/issues/72)) ([4b1b8d8](https://github.com/dan-petty/github-workflows/commit/4b1b8d8964084d88c6368f8be174c5f4ada8ca8f))
* **deps:** update uv to v0.13.12 ([#91](https://github.com/dan-petty/github-workflows/issues/91)) ([cb35708](https://github.com/dan-petty/github-workflows/commit/cb357082e92bc418810a11d93171abedb1d711be))

## [0.5.2](https://github.com/dan-petty/github-workflows/compare/v0.5.1...v0.5.2) (2026-12-01)


### Bug Fixes

* **ci:** survive a failed chart download in k8s-validate ([#67](https://github.com/dan-petty/github-workflows/issues/67)) ([067cbea](https://github.com/dan-petty/github-workflows/commit/067cbea40302141eaf2a8a0fe54b4c653c1a7dd8)), closes [#57](https://github.com/dan-petty/github-workflows/issues/57)

## [0.5.1](https://github.com/dan-petty/github-workflows/compare/v0.5.0...v0.5.1) (2026-12-01)


### Bug Fixes

* **ci:** set DO_NOT_TRACK in the reusable release workflow ([#60](https://github.com/dan-petty/github-workflows/issues/60)) ([ad99d3b](https://github.com/dan-petty/github-workflows/commit/ad99d3bf8f171a333af48db9e40a52a6497dc877)), closes [#59](https://github.com/dan-petty/github-workflows/issues/59)

## [0.5.0](https://github.com/dan-petty/github-workflows/compare/v0.4.1...v0.5.0) (2026-12-01)


### Features

* **ci:** call a publish workflow after a release ([#50](https://github.com/dan-petty/github-workflows/issues/50)) ([dcd1602](https://github.com/dan-petty/github-workflows/commit/dcd16022eaa0e6fb7c17349a1c037e5f6ae22f97)), closes [#48](https://github.com/dan-petty/github-workflows/issues/48)

## [0.4.1](https://github.com/dan-petty/github-workflows/compare/v0.4.0...v0.4.1) (2026-11-30)


### Bug Fixes

* **ci:** keep the caller mise config out of K8s Validate ([#44](https://github.com/dan-petty/github-workflows/issues/44)) ([85fe383](https://github.com/dan-petty/github-workflows/commit/85fe383e7ad626dd86a590a56bda71f9d1e5d4a6)), closes [#34](https://github.com/dan-petty/github-workflows/issues/34)

## [0.4.0](https://github.com/dan-petty/github-workflows/compare/v0.3.2...v0.4.0) (2026-11-30)


### Features

* **ci:** pass static title scopes from the answers ([#40](https://github.com/dan-petty/github-workflows/issues/40)) ([d11457e](https://github.com/dan-petty/github-workflows/commit/d11457eebc7670f04137f08b3077b22bf2fb04c9)), closes [#7](https://github.com/dan-petty/github-workflows/issues/7)

## [0.3.2](https://github.com/dan-petty/github-workflows/compare/v0.3.1...v0.3.2) (2026-11-30)


### Bug Fixes

* **ci:** keep the caller mise config out of the job Lint ([#35](https://github.com/dan-petty/github-workflows/issues/35)) ([8c7a717](https://github.com/dan-petty/github-workflows/commit/8c7a71709b163eb7b995df306033237005345fa6))

## [0.3.1](https://github.com/dan-petty/github-workflows/compare/v0.3.0...v0.3.1) (2026-11-30)


### Bug Fixes

* **ci:** stop the cancelled run of the title check ([#31](https://github.com/dan-petty/github-workflows/issues/31)) ([8c6efba](https://github.com/dan-petty/github-workflows/commit/8c6efba68fd04a16fad12f74ed94e3980ff78029)), closes [#30](https://github.com/dan-petty/github-workflows/issues/30)

## [0.3.0](https://github.com/dan-petty/github-workflows/compare/v0.2.0...v0.3.0) (2026-11-30)


### Features

* **ci:** add the reusable workflow lint.yml ([#23](https://github.com/dan-petty/github-workflows/issues/23)) ([d35eb73](https://github.com/dan-petty/github-workflows/commit/d35eb735af127298d64749e30435b01217efb623)), closes [#21](https://github.com/dan-petty/github-workflows/issues/21)

## [0.2.0](https://github.com/dan-petty/github-workflows/compare/v0.1.0...v0.2.0) (2026-11-28)


### Features

* an answer for the labels that are not scopes ([#9](https://github.com/dan-petty/github-workflows/issues/9)) ([1b19536](https://github.com/dan-petty/github-workflows/commit/1b19536eb5c272bdb98f574e10718f825736075e)), closes [#5](https://github.com/dan-petty/github-workflows/issues/5)

## 0.1.0 (2026-11-27)


### Features

* move the workflows and template from infra ([#3](https://github.com/dan-petty/github-workflows/issues/3)) ([25a4b90](https://github.com/dan-petty/github-workflows/commit/25a4b90fe61c95049f0afb267a24556c2c628284)), closes [#2](https://github.com/dan-petty/github-workflows/issues/2)
