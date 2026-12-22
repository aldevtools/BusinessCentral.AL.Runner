enum 130400 "NOT Kind"
{
    Extensible = true;
    value(0; First) { Caption = 'First Cap'; }
    value(7; Seventh) { Caption = 'Seventh Cap'; }
}

table 130401 "NOT Row"
{
    fields
    {
        field(1; K; Integer) { }
        field(2; Opt; Option) { OptionMembers = " ",Open,Closed; OptionCaption = ' ,Open Cap,Closed Cap'; }
        field(3; Kind; Enum "NOT Kind") { }
        field(4; Plain; Option) { OptionMembers = " ",Open,Closed; }
        field(5; Same; Option) { OptionMembers = Open,Closed; OptionCaption = 'Open,Closed'; }
        field(6; Swap; Option) { OptionMembers = Open,Closed; OptionCaption = 'Closed,Open'; }
        field(7; Size; Option) { OptionMembers = S,M,L; OptionCaption = 'Small,Medium,Large'; }
    }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 130402 "NOT Helper"
{
    procedure FormatOf(V: Variant): Text
    begin
        exit(Format(V));
    end;

    // The comparison of the corpus Assert fixture (Format of both in format 2).
    procedure AreEqual(Expected: Variant; Actual: Variant): Boolean
    begin
        exit(Format(Expected, 0, 2) = Format(Actual, 0, 2));
    end;

    procedure Seed()
    var
        Row: Record "NOT Row";
    begin
        Row.DeleteAll();
        Row.K := 1;
        Row.Opt := Row.Opt::Open;
        Row.Size := Row.Size::S;
        Row.Insert();
        Row.K := 2;
        Row.Opt := Row.Opt::Closed;
        Row.Size := Row.Size::M;
        Row.Swap := Row.Swap::Closed;
        Row.Insert();
    end;
}
