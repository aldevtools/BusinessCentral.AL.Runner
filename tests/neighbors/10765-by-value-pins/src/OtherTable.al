// A record handed by value to a procedure of another table, Buffer.Proc(Entry): the shapes of
// corpus:"BVT By Value Table Proc Tests" and the ones next to them. Each shape that refuses is in a codeunit of its own.
table 50700 "BP Entry"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Kind; Code[10]) { }
        field(3; "Kind Filter"; Code[10]) { FieldClass = FlowFilter; }
        field(4; Qty; Decimal) { }
        field(5; Total; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = sum("BP Entry".Qty where(Kind = field("Kind Filter")));
        }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
        key(ByKind; Kind) { }
    }

    procedure Seed()
    var
        Holder: Record "BP Holder";
        I: Integer;
    begin
        DeleteAll();
        Holder.DeleteAll();
        for I := 1 to 3 do begin
            Init();
            "Entry No." := I;
            Kind := 'A';
            if I = 3 then
                Kind := 'B';
            Qty := I;
            Insert();
        end;
    end;

    procedure OwnCaller(Shape: Integer): Text
    var
        Entry: Record "BP Entry";
    begin
        Entry.Get(1);
        case Shape of
            1:
                Entry.SetRange(Kind, 'B');
            2:
                begin
                    Entry.FilterGroup(2);
                    Entry.SetRange("Kind Filter", 'B');
                    Entry.FilterGroup(0);
                end;
            3:
                begin
                    Entry.SetCurrentKey(Kind);
                    Entry.Ascending(false);
                    Entry.SetRange(Kind, 'B');
                    Entry.FilterGroup(2);
                end;
            4:
                begin
                    Entry.Mark(true);
                    Entry.SetRange(Kind, 'B');
                end;
            5:
                begin
                    Entry.SetRange(Kind, 'B');
                    exit(OwnObsolete(Entry));
                end;
            6:
                begin
                    Entry.SetRange(Kind, 'B');
                    if OwnTry(Entry) then
                        exit('ok');
                    exit(GetLastErrorText());
                end;
            7:
                begin
                    Entry.SetRange(Kind, 'B');
                    exit(OwnSecond(1, Entry));
                end;
        end;
        exit(OwnCallee(Entry));
    end;

    [Obsolete('A neighbor: an attribute.', '1.0')]
    procedure OwnObsoleteCaller(): Text
    var
        Entry: Record "BP Entry";
    begin
        Entry.SetRange(Kind, 'B');
        exit(OwnCallee(Entry));
    end;

    [TryFunction]
    procedure OwnTryCaller()
    var
        Entry: Record "BP Entry";
    begin
        Entry.SetRange(Kind, 'B');
        Expect(OwnCallee(Entry));
    end;

    local procedure OwnCallee(E: Record "BP Entry"): Text
    begin
        exit(E.View());
    end;

    local procedure OwnSecond(No: Integer; E: Record "BP Entry"): Text
    begin
        exit(E.View());
    end;

    [Obsolete('A neighbor: an attribute.', '1.0')]
    local procedure OwnObsolete(E: Record "BP Entry"): Text
    begin
        exit(E.View());
    end;

    [TryFunction]
    local procedure OwnTry(E: Record "BP Entry")
    begin
        Expect(E.View());
    end;

    procedure Expect(Got: Text)
    begin
        if Got <> 'f={} n=3 key=Entry No. asc=Yes grp=0' then
            Error('%1', Got);
    end;

    procedure View(): Text
    begin
        exit('f={' + GetFilters() + '} n=' + Format(Count()) + ' key=' + CurrentKey() + ' asc=' + Format(Ascending()) + ' grp=' + Format(FilterGroup()));
    end;
}

table 50701 "BP Buffer"
{
    TableType = Temporary;
    fields { field(1; "Line No."; Integer) { } }
    keys { key(PK; "Line No.") { Clustered = true; } }

    procedure Describe(E: Record "BP Entry"): Text
    begin
        exit(E.View());
    end;

    procedure Second(No: Integer; E: Record "BP Entry"): Text
    begin
        exit(E.View());
    end;

    [Obsolete('A neighbor: an attribute.', '1.0')]
    procedure DescribeObsolete(E: Record "BP Entry"): Text
    begin
        exit(E.View());
    end;

    [TryFunction]
    procedure TryDescribe(E: Record "BP Entry")
    begin
        E.Expect(E.View());
    end;

    procedure Numbers(N: Record Integer): Text
    begin
        exit(N.GetFilters());
    end;

    [IntegrationEvent(false, false)]
    procedure OnThing(E: Record "BP Entry")
    begin
    end;
}

table 50702 "BP Holder"
{
    fields { field(1; "Line No."; Integer) { } field(2; Mode; Integer) { trigger OnValidate() begin Check(); end; } }
    keys { key(PK; "Line No.") { Clustered = true; } }

    trigger OnInsert()
    var
        Entry: Record "BP Entry";
        Buffer: Record "BP Buffer";
    begin
        Entry.SetRange(Kind, 'B');
        Entry.Expect(Buffer.Describe(Entry));
    end;

    trigger OnModify()
    var
        Entry: Record "BP Entry";
        Buffer: Record "BP Buffer";
    begin
        Entry.SetRange(Kind, 'B');
        Entry.Expect(Buffer.Describe(Entry));
    end;

    trigger OnDelete()
    var
        Entry: Record "BP Entry";
        Buffer: Record "BP Buffer";
    begin
        Entry.SetRange(Kind, 'B');
        Entry.Expect(Buffer.Describe(Entry));
    end;

    trigger OnRename()
    var
        Entry: Record "BP Entry";
        Buffer: Record "BP Buffer";
    begin
        Entry.SetRange(Kind, 'B');
        Entry.Expect(Buffer.Describe(Entry));
    end;

    procedure Check()
    var
        Entry: Record "BP Entry";
        Buffer: Record "BP Buffer";
    begin
        Entry.SetCurrentKey(Kind);
        Entry.SetRange(Kind, 'B');
        Entry.Expect(Buffer.Describe(Entry));
    end;

    [Obsolete('A neighbor: an attribute.', '1.0')]
    procedure CheckObsolete()
    var
        Entry: Record "BP Entry";
        Buffer: Record "BP Buffer";
    begin
        Entry.SetCurrentKey(Kind);
        Entry.SetRange(Kind, 'B');
        Entry.Expect(Buffer.Describe(Entry));
    end;
}

codeunit 50703 "BP Caller"
{
    [TryFunction]
    procedure TryCaller()
    var
        Entry: Record "BP Entry";
        Buffer: Record "BP Buffer";
    begin
        Entry.SetRange(Kind, 'B');
        Entry.Expect(Buffer.Describe(Entry));
    end;

    procedure Isolated(Lvl: IsolationLevel; Shape: Integer): Text
    var
        Entry: Record "BP Entry";
        Buffer: Record "BP Buffer";
    begin
        Entry.ReadIsolation := Lvl;
        if Shape = 2 then
            Entry.SetCurrentKey(Kind);
        Entry.SetRange(Kind, 'B');
        exit(Buffer.Describe(Entry));
    end;

    [EventSubscriber(ObjectType::Table, Database::"BP Buffer", 'OnThing', '', false, false)]
    local procedure HandleThing(E: Record "BP Entry")
    begin
        E.Expect(E.View());
    end;
}
