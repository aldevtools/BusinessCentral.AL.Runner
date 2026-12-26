// The nl-BE and it-CH files are dropped too. nl-BE has a second, regular file; nl-NL and it-IT are regular. The units of each table are in the
// dropped files and, by its name, in the second file, the files of the primary language and the en-US file: "TDF Second" in all of them,
// "TDF Primary" in the last two, "TDF English" in the last one, "TDF Gone" in none. `Repeated` has two units in a file.
table 52223 "TDF Second"
{
    Caption = 'Second table';

    fields
    {
        field(1; K; Integer) { }
        field(2; "Text"; Integer) { Caption = 'Second field'; }
        field(3; Repeated; Integer) { Caption = 'Repeated field'; }
    }
}

table 52224 "TDF Primary"
{
    Caption = 'Primary table';

    fields
    {
        field(1; K; Integer) { }
        field(2; "Text"; Integer) { Caption = 'Primary field'; }
    }
}

table 52225 "TDF English"
{
    Caption = 'English table';

    fields
    {
        field(1; K; Integer) { }
        field(2; "Text"; Integer) { Caption = 'English field'; }
    }
}

table 52226 "TDF Gone"
{
    Caption = 'Gone table';

    fields
    {
        field(1; K; Integer) { }
        field(2; "Text"; Integer) { Caption = 'Gone field'; }
    }
}

// Units in the en-US file only: the source again, another text, and one without a `translate` attribute.
table 52228 "TDF Kept"
{
    fields
    {
        field(1; K; Integer) { }
        field(2; Same; Integer) { Caption = 'Same field'; }
        field(3; Other; Integer) { Caption = 'Other field'; }
        field(4; Bare; Integer) { Caption = 'Bare field'; }
        field(5; "Same Option"; Option)
        {
            OptionMembers = a,b;
            OptionCaption = 'One,Two';
        }
        field(6; "Other Option"; Option)
        {
            OptionMembers = a,b;
            OptionCaption = 'One,Two';
        }
    }
}

query 52227 "TDF Repeated"
{
    elements
    {
        dataitem(D; "TDF Second")
        {
            column(Repeated; Repeated) { }
        }
    }
}
