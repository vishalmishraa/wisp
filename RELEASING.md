# Publish a Wisp release

The workflow builds on Apple Silicon. It creates ad-hoc signed builds with unsigned installers. There is no Developer ID signing or notarization step.

1. Start from current main. Pick a new stable version. For example, run `scripts/version 0.3.0` on macOS. This updates Cargo.toml, Cargo.lock and Info.plist, including the bundle build number.
2. Run `scripts/cargo fmt --check`, `scripts/cargo test --locked`, `scripts/build` and `scripts/package`. Play a local file, an HTTPS HLS stream and an embeddable YouTube video. Exercise PiP resizing, opacity, click-through and restoring the controls.
3. Commit the three version files and merge the change. Wait for the main build to pass and check its downloadable artifact. The workflow also accepts manual runs for testing without publishing.
4. From the tested main commit, create and push the matching tag.

```sh
git switch main
git pull --ff-only
scripts/version
git tag -a v0.3.0 -m "Wisp 0.3.0"
git push origin v0.3.0
```

The tag must equal the app version with a leading `v`. A tag push runs the same checks again and passes the verified files to a separate release job. Only that job gets write access to repository contents. It verifies all four SHA-256 hashes and creates a GitHub Release with generated notes. The demo is separate from the application.

Check [Actions](https://github.com/vishalmishraa/wisp/actions) and [Releases](https://github.com/vishalmishraa/wisp/releases). Download the four assets and SHA256SUMS into a clean directory and run `shasum -a 256 -c SHA256SUMS`. Test the downloaded app on a clean Mac before recommending it to users. Publish fixes as a new version to keep existing releases reproducible.
