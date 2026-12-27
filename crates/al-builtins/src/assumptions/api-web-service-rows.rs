ApiWebServiceRows => {
    id: "api-web-service-rows",
    assumed: "The virtual table Api Web Service (2000000193) has one row per value of APIVersion of each API page and API query of an app that is not Microsoft's, and no row for any other object; a row in Tenant Web Service adds none. Service Name is EntitySetName, Publisher and Group are APIPublisher and APIGroup, Published is true, Package ID is the App Package ID of AllObj, SystemId and SystemCreatedAt are blank (al-vm platform/api_web_service.rs). The rows come in the order of the primary key. Insert, Modify, ModifyAll, Rename, Delete and DeleteAll on a record that is not temporary raise that the table is read-only (al-vm read_only_tables.rs). Every read and every one of these writes is flagged. Refused (al-vm records/read_only_writes.rs): Insert, Modify, Delete, DeleteAll and ModifyAll with RunTrigger, an Insert of a row that is listed, a Modify, Delete or Rename of a row that does not exist, a ModifyAll or DeleteAll that finds no row, and Truncate. Also refused:a read that can reach an API object of a Microsoft app or one that declares no publisher, group or version, and a read of a column that only newer builds declare (Object Name, AL Namespace, Insert Allowed, Modify Allowed, Delete Allowed).",
    tests: "None: no Microsoft test run on BC for this table here.",
    probe: "Corpus PR 2965 (open), tests/al-language/platform/system-tables/ApiWebServiceRows.al: rows and Published per object kind, filters, order, Get, Package ID, RecordRef, writes, temporary record, Tenant Web Service and CreateAPITool. Corpus PR 2974 (open), tests/al-language/platform/system-tables/ApiWebServiceNewFields.al: the columns of newer builds, not asserted yet.",
    awaiting: Awaiting {
        issues: &[8259],
        cases: &[r#"corpus-pr2965:"TBL AWS Tests""#],
        since: "2026-12-27",
    },
}
