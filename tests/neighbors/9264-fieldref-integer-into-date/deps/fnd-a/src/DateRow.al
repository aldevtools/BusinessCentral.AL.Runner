// Table 54426 of corpus PR 2259 (tests/al-language-xapp-a/FkxXaDateRow.al): a Date field in no key of its own app.
table 50390 "FND XA Date Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}
