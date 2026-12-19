table 50200 "N7586 Row"
{
    fields
    {
        field(1; Id; Code[20]) { }
        field(2; Tag; Text[30]) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

page 50200 "N7586 Card"
{
    PageType = Card;
    SourceTable = "N7586 Row";
}

query 50200 "N7586 Query"
{
    elements
    {
        dataitem(Row; "N7586 Row")
        {
            column(Id; Id) { }
        }
    }
}

codeunit 50200 "N7586 Code"
{
}

// The table with the id of Customer: the gate of a report or query with a record reads the id 18 (the probe's record is a Customer).
table 18 "N7586 Customer"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

query 50201 "N7586 Customer Query"
{
    elements
    {
        dataitem(Cust; "N7586 Customer")
        {
            column(No; "No.") { }
        }
    }
}

report 50200 "N7586 Customer Report"
{
    dataset
    {
        dataitem(Cust; "N7586 Customer") { }
    }
}

page 50201 "N7586 Temporary Card"
{
    PageType = Card;
    SourceTable = "N7586 Row";
    SourceTableTemporary = true;
}

page 50202 "N7586 Extended Card"
{
    PageType = Card;
    SourceTable = "N7586 Row";
}

pageextension 50200 "N7586 Card Extension" extends "N7586 Extended Card"
{
}

page 50203 "N7586 Worksheet"
{
    PageType = Worksheet;
    SourceTable = "N7586 Row";
}

table 50204 "N7586 Int Row"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Tag; Text[30]) { }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}

page 50204 "N7586 Int List"
{
    PageType = List;
    SourceTable = "N7586 Int Row";
}

table 50205 "N7586 Triple"
{
    fields
    {
        field(1; Id; Code[20]) { }
        field(2; A; Integer) { }
        field(3; B; Integer) { }
        field(4; Tag; Text[30]) { }
    }
    keys { key(PK; Id, A, B) { Clustered = true; } }
}
