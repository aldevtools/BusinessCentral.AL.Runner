table 130420 "NOTR Row"
{
    fields
    {
        field(1; K; Integer) { }
        field(2; Opt; Option) { OptionMembers = " ",Open,Closed; OptionCaption = ' ,Open Cap,Closed Cap'; }
    }
    keys { key(PK; K) { Clustered = true; } }
}

// Its own table: the runner refuses any record use of a table whose OptionCaption is longer than its MaxLength.
table 130425 "NOTR Long"
{
    fields
    {
        field(1; K; Integer) { }
        field(3; Long; Option) { OptionMembers = A,B; OptionCaption = 'Alpha,Beta', MaxLength = 3; }
    }
    keys { key(PK; K) { Clustered = true; } }
}

tableextension 130421 "NOTR Row Ext" extends "NOTR Row"
{
    fields
    {
        field(10; ExtOpt; Option) { OptionMembers = " ",Open,Closed; OptionCaption = ' ,Open Ext,Closed Ext'; }
    }
}

codeunit 130422 "NOTR Helper"
{
    procedure FormatOf(V: Variant): Text
    begin
        exit(Format(V));
    end;

    [IntegrationEvent(false, false)]
    procedure OnVariant(V: Variant; var Result: Text)
    begin
    end;
}

codeunit 130423 "NOTR Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NOTR Helper", 'OnVariant', '', false, false)]
    local procedure FormatIt(V: Variant; var Result: Text)
    begin
        Result := Format(V);
    end;
}

// A table whose field is modified by an extension that sets only Caption: not the measured shape, so main's text.
table 130426 "NOTR Row Modified"
{
    fields
    {
        field(1; K; Integer) { }
        field(2; Opt; Option) { OptionMembers = " ",Open,Closed; OptionCaption = ' ,Open Cap,Closed Cap'; }
    }
    keys { key(PK; K) { Clustered = true; } }
}

tableextension 130427 "NOTR Row Modified Ext" extends "NOTR Row Modified"
{
    fields
    {
        modify(Opt) { Caption = 'Opt X'; }
    }
}
