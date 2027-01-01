// The table and the sourceless FactBox part of the reporter's repro (al-runner issue 10340) under other names.
table 79900 "NSP Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Message; Text[100]) { }
        field(3; Num; Integer) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 79901 "NSP Message Part"
{
    PageType = CardPart;
    Editable = false;

    layout
    {
        area(Content)
        {
            field(MessageText; MessageText)
            {
                ApplicationArea = All;
                Caption = 'Message Text';
            }
        }
    }

    procedure SetMessage(NewMessage: Text)
    begin
        MessageText := NewMessage;
        CurrPage.Update(false);
    end;

    var
        MessageText: Text;
}
