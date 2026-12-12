codeunit 98641 "NHL Helper"
{
    procedure Say(Text: Text)
    begin
        Message(Text);
    end;
}

table 98642 "NHL Row"
{
    fields
    {
        field(1; "Key"; Code[20]) { }
    }
    keys
    {
        key(PK; "Key") { Clustered = true; }
    }
}
