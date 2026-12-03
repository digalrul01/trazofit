# Data and media attribution

## Open Food Facts

TrazoFit reads product names, nutrition fields and product image URLs from Open
Food Facts. The database is published under the Open Database License (ODbL);
individual database contents use the Database Contents License (DbCL), and
product images have separate Creative Commons Attribution-ShareAlike terms.
Keep the in-app source credit visible, identify Open Food Facts as the source,
and review the current reuse/API requirements before each release. If TrazoFit
contributes corrected or new product data, verify the contribution workflow and
license consent for any uploaded images first.

Official references:

- API and licensing overview: <https://openfoodfacts.github.io/documentation/docs/Product-Opener/api/>
- License guidance: <https://openfoodfacts.github.io/documentation/docs/Product-Opener/api/tutorials/license-be-on-the-legal-side/>
- Reuse contact: <https://openfoodfacts.github.io/documentation/docs/Product-Opener/api/tutorials/get-in-touch-with-openfoodfacts/>

## Gym visual exercise media

The exercise dataset carries the attribution `© Gym visual — https://gymvisual.com/`
and exercise detail displays it. This credit does not itself grant usage rights.
The published Gym visual terms describe a commercial royalty-free license for
the non-watermarked media purchased under that license, while restricting
redistribution and some resale/on-demand uses. The repository does not currently
record per-asset purchase receipts or a rights-holder confirmation that every
bundled/remote image is covered for TrazoFit's distribution model.

## Required before store submission

- [ ] Export the IDs and resolved URLs for every exercise image/animation used
      from `assets/exercises/exercises_dataset.json` and the runtime media URL
      resolver.
- [ ] Match every shipped or remotely shown Gym visual asset to an order,
      license/account holder, and proof that it is the non-watermarked media
      covered by that license.
- [ ] Confirm in writing with Gym visual that the license covers this app's
      store distribution and monetization model, including any paid download,
      subscription, on-demand access or third-party/white-label distribution.
- [ ] Preserve the `© Gym visual — https://gymvisual.com/` credit wherever the
      media is shown and keep the media unavailable for reuse or download.
- [ ] If any asset lacks adequate rights, replace it with original or clearly
      licensed media before shipping; do not treat dataset inclusion as a license.
- [ ] Recheck Open Food Facts attribution, current ODbL/DbCL and image-license
      notices, API terms, and contribution consent for the exact release build.

Official Gym visual references:

- License: <https://gymvisual.com/content/9-license>
- Terms and conditions: <https://gymvisual.com/content/3-terms-and-conditions-of-use>
