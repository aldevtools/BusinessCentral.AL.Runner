// Stand-ins, published as "Microsoft", for Customer (18) and Vendor (23): the ids records/xrec.rs refused before (head of
// session 8) and main served (corpus PR 1812, XRecPartialMsTests.al; PR 1829 for 23). No Microsoft code.
table 18 "XRNC Cust"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 23 "XRNC Vend"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}
