//! `GetUrl(ClientType::Api, <company>)` with public base addresses: `<base>/api//companies(<id>)`, `<id>` the SystemId of the
//! Company row the name has, as lower case text without braces (corpus PR 2176 `ApiId_*`; cell `Company_SOAP_To_Api` of
//! tests/al-language-https-geturl-shapes-a, local corpus commit 7c0bdce02). Trailing blanks of the name are ignored (cells
//! `Api_Name_*_Trailing_Blanks`, 0 to 3 blanks equal). A name no row has, or has in another case, gives the empty text; so
//! does a name with one leading blank and no row (cell `Session_Name_Leading_Blank`). Assumption `geturl-public-base-urls`
//! (marked by the base). On the http tier the form is refused (`service_address`).

use super::base::Base;
use crate::Session;
use crate::platform::CompanyRow;
use al_builtins::native::{Signal, unsupported};
use al_builtins::value::Value;

impl Session {
    /// The Api address of the company `name` (not empty) after `base`.
    pub(super) fn api_company(&self, base: &Base, name: &str) -> Result<Value, Signal> {
        let refuse = |why: &str| {
            unsupported(format!(
                "GetUrl(ClientType::Api) with a company on a service tier with public base addresses: {why} (not pinned)"
            ))
        };
        let key = name.trim_end_matches(' ');
        if key.is_empty() {
            return refuse("a company name of blanks only");
        }
        if key.starts_with("  ") {
            return refuse("a company name with two or more leading blanks");
        }
        match self.company_system_id(key)? {
            CompanyRow::Found(_) if key.starts_with(' ') => refuse("a company name with a leading blank and a row"),
            CompanyRow::Found(id) => Ok(base.with(&format!(
                "/api//companies({})",
                al_builtins::pagefmt::guid_text(&id).trim_matches(['{', '}'])
            ))),
            CompanyRow::Missing => Ok(base.none()),
            CompanyRow::NotLoaded => refuse("a company id: the program has no Company table"),
        }
    }
}
