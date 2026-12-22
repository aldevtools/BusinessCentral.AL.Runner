//! Measured permission rules: lower-case `[InherentPermissions]` letters and the `IndirectRead` text
//! (`inherent_letter`, corpus PR 2452), and the cells that corpus:"LT PC Probes" pins, run in the measured shapes only:
//! denied reads (`reads`) and the object grant of extension code (`extension_code`). Al-language-testlibraries/test-framework/testpermissions/BiTp*.al pin the
//! Insert the test runner's permission sets deny (`runner_sets_insert`).
mod extension_code;
mod inherent_letter;
pub(crate) mod reads;
mod runner_sets_insert;
