codeunit 78620 "MLN Pub"
{
    [IntegrationEvent(false, false)]
    procedure ES(var Value: Option; Mode: Integer; var Seen: Text)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure EN(var Value: Option; Mode: Integer; var Seen: Text)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure EM(var Value: Option; Mode: Integer; var Seen: Text)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure EB(var Value: Option; Mode: Integer; var Seen: Text)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure EW(var Value: Option First,Second,Third; Mode: Integer; var Seen: Text)
    begin
    end;

}

codeunit 78621 "MLN Static"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MLN Pub", 'ES', '', false, false)]
    local procedure HS(var Value: Option; Mode: Integer; var Seen: Text)
    begin
        Seen += 's:' + Format(Value) + '|' + Format(Value, 0, 2) + ';';
        case Mode of
            2:
                Value := 2;
            3:
                Value := 7;
            4:
                Value := -1;
            9:
                begin
                    Value := 2;
                    Error('after write');
                end;
        end;
    end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MLN Pub", 'EN', '', false, false)]
    local procedure HN(Mode: Integer; var Seen: Text)
    begin
        Seen += 'n:notake;';
    end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MLN Pub", 'EB', '', false, false)]
    local procedure HB(var Value: Option; Mode: Integer; var Seen: Text)
    begin
        Seen += 's:' + Format(Value) + '|' + Format(Value, 0, 2) + ';';
        case Mode of
            2:
                Value := 2;
            3:
                Value := 7;
            4:
                Value := -1;
            9:
                begin
                    Value := 2;
                    Error('after write');
                end;
        end;
    end;
}

codeunit 78622 "MLN Manual"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MLN Pub", 'EM', '', false, false)]
    local procedure HM(var Value: Option; Mode: Integer; var Seen: Text)
    begin
        Seen += 'm:' + Format(Value) + '|' + Format(Value, 0, 2) + ';';
        case Mode of
            2:
                Value := 2;
            3:
                Value := 7;
            4:
                Value := -1;
            9:
                begin
                    Value := 2;
                    Error('after write');
                end;
        end;
    end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MLN Pub", 'EB', '', false, false)]
    local procedure HB(var Value: Option; Mode: Integer; var Seen: Text)
    begin
        Seen += 'm:' + Format(Value) + '|' + Format(Value, 0, 2) + ';';
        case Mode of
            2:
                Value := 2;
            3:
                Value := 7;
            4:
                Value := -1;
            9:
                begin
                    Value := 2;
                    Error('after write');
                end;
        end;
    end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MLN Pub", 'EW', '', false, false)]
    local procedure HW(var Value: Option; Mode: Integer; var Seen: Text)
    begin
        Seen += 'm:' + Format(Value) + '|' + Format(Value, 0, 2) + ';';
        case Mode of
            2:
                Value := 2;
            3:
                Value := 7;
            4:
                Value := -1;
            9:
                begin
                    Value := 2;
                    Error('after write');
                end;
        end;
    end;
}

table 78623 "MLN Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Opt; Option) { OptionMembers = First,Second,Third; }
        field(3; Cap; Option) { OptionMembers = First,Second,Third; OptionCaption = 'One,Two,Three'; }
        field(4; ModCap; Option) { OptionMembers = First,Second,Third; }
    }
    keys
    {
        key(PK; Id) { }
    }

    procedure RaiseField(): Text
    var
        P: Codeunit "MLN Pub";
        Seen: Text;
    begin
        Rec.Opt := 1;
        P.ES(Rec.Opt, 2, Seen);
        exit(Seen + Format(Rec.Opt) + '|' + Format(Rec.Opt, 0, 2));
    end;
}

tableextension 78625 "MLN Row Ext" extends "MLN Row"
{
    fields
    {
        modify(ModCap) { OptionCaption = 'One,Two,Three'; }
    }
}

codeunit 78624 "MLN Tests"
{
    Subtype = Test;

    var
        G: Option First,Second,Third;
        GRow: Record "MLN Row";
        Other: Option A,B,C;

    [Test]
    procedure PublisherWithMembersOtherListManualUnbound()
    var
        P: Codeunit "MLN Pub";
        M1: Codeunit "MLN Manual";
        M2: Codeunit "MLN Manual";
        Row: Record "MLN Row";
        V: Option First,Second,Third;
        Arr: array[2] of Option First,Second,Third;
        Seen: Text;
    begin
        V := V::Second;
        Other := Other::B;
        P.EW(Other, 2, Seen);
        Seen += Format(Other) + '|' + Format(Other, 0, 2);
        Check(Seen, 'B|1');
    end;

    [Test]
    procedure StaticLocalWrite()
    var
        P: Codeunit "MLN Pub";
        M1: Codeunit "MLN Manual";
        M2: Codeunit "MLN Manual";
        Row: Record "MLN Row";
        V: Option First,Second,Third;
        Arr: array[2] of Option First,Second,Third;
        Seen: Text;
    begin
        V := V::Second;
        P.ES(V, 2, Seen);
        Seen += Format(V) + '|' + Format(V, 0, 2);
        Check(Seen, 's:Second|1;Third|2');
    end;

    [Test]
    procedure StaticWritePast()
    var
        P: Codeunit "MLN Pub";
        M1: Codeunit "MLN Manual";
        M2: Codeunit "MLN Manual";
        Row: Record "MLN Row";
        V: Option First,Second,Third;
        Arr: array[2] of Option First,Second,Third;
        Seen: Text;
    begin
        V := V::Second;
        P.ES(V, 3, Seen);
        Seen += Format(V) + '|' + Format(V, 0, 2);
        Check(Seen, 's:Second|1;7|7');
    end;

    [Test]
    procedure StaticWriteNegative()
    var
        P: Codeunit "MLN Pub";
        M1: Codeunit "MLN Manual";
        M2: Codeunit "MLN Manual";
        Row: Record "MLN Row";
        V: Option First,Second,Third;
        Arr: array[2] of Option First,Second,Third;
        Seen: Text;
    begin
        V := V::Second;
        P.ES(V, 4, Seen);
        Seen += Format(V) + '|' + Format(V, 0, 2);
        Check(Seen, 's:Second|1;-1|-1');
    end;

    [Test]
    procedure SubscriberWithoutTheParameter()
    var
        P: Codeunit "MLN Pub";
        M1: Codeunit "MLN Manual";
        M2: Codeunit "MLN Manual";
        Row: Record "MLN Row";
        V: Option First,Second,Third;
        Arr: array[2] of Option First,Second,Third;
        Seen: Text;
    begin
        V := V::Second;
        P.EN(V, 2, Seen);
        Seen += Format(V) + '|' + Format(V, 0, 2);
        Check(Seen, 'n:notake;Second|1');
    end;

    [Test]
    procedure ManualNeverBound()
    var
        P: Codeunit "MLN Pub";
        M1: Codeunit "MLN Manual";
        M2: Codeunit "MLN Manual";
        Row: Record "MLN Row";
        V: Option First,Second,Third;
        Arr: array[2] of Option First,Second,Third;
        Seen: Text;
    begin
        V := V::Second;
        P.EM(V, 2, Seen);
        Seen += Format(V) + '|' + Format(V, 0, 2);
        Check(Seen, 'Second|1');
    end;

    [Test]
    procedure ManualBound()
    var
        P: Codeunit "MLN Pub";
        M1: Codeunit "MLN Manual";
        M2: Codeunit "MLN Manual";
        Row: Record "MLN Row";
        V: Option First,Second,Third;
        Arr: array[2] of Option First,Second,Third;
        Seen: Text;
    begin
        V := V::Second;
        BindSubscription(M1);
        P.EM(V, 2, Seen);
        Seen += Format(V) + '|' + Format(V, 0, 2);
        Check(Seen, 'm:Second|1;Third|2');
    end;

    [Test]
    procedure ManualBoundThenUnbound()
    var
        P: Codeunit "MLN Pub";
        M1: Codeunit "MLN Manual";
        M2: Codeunit "MLN Manual";
        Row: Record "MLN Row";
        V: Option First,Second,Third;
        Arr: array[2] of Option First,Second,Third;
        Seen: Text;
    begin
        V := V::Second;
        BindSubscription(M1);
        UnbindSubscription(M1);
        P.EM(V, 2, Seen);
        Seen += Format(V) + '|' + Format(V, 0, 2);
        Check(Seen, 'Second|1');
    end;

    [Test]
    procedure ManualBoundTwice()
    var
        P: Codeunit "MLN Pub";
        M1: Codeunit "MLN Manual";
        M2: Codeunit "MLN Manual";
        Row: Record "MLN Row";
        V: Option First,Second,Third;
        Arr: array[2] of Option First,Second,Third;
        Seen: Text;
    begin
        V := V::Second;
        BindSubscription(M1);
        BindSubscription(M2);
        P.EM(V, 2, Seen);
        Seen += Format(V) + '|' + Format(V, 0, 2);
        Check(Seen, 'm:Second|1;m:Third|2;Third|2');
    end;

    [Test]
    procedure StaticAndManualBound()
    var
        P: Codeunit "MLN Pub";
        M1: Codeunit "MLN Manual";
        M2: Codeunit "MLN Manual";
        Row: Record "MLN Row";
        V: Option First,Second,Third;
        Arr: array[2] of Option First,Second,Third;
        Seen: Text;
    begin
        V := V::Second;
        BindSubscription(M1);
        P.EB(V, 2, Seen);
        Seen += Format(V) + '|' + Format(V, 0, 2);
        Check(Seen, 's:Second|1;m:Third|2;Third|2');
    end;

    [Test]
    procedure StaticAndManualUnbound()
    var
        P: Codeunit "MLN Pub";
        M1: Codeunit "MLN Manual";
        M2: Codeunit "MLN Manual";
        Row: Record "MLN Row";
        V: Option First,Second,Third;
        Arr: array[2] of Option First,Second,Third;
        Seen: Text;
    begin
        V := V::Second;
        P.EB(V, 2, Seen);
        Seen += Format(V) + '|' + Format(V, 0, 2);
        Check(Seen, 's:Second|1;Third|2');
    end;

    [Test]
    procedure ByValueTwice()
    var
        P: Codeunit "MLN Pub";
        M1: Codeunit "MLN Manual";
        M2: Codeunit "MLN Manual";
        Row: Record "MLN Row";
        V: Option First,Second,Third;
        Arr: array[2] of Option First,Second,Third;
        Seen: Text;
        Inner: Text;
    begin
        V := V::Second;
        Inner := Twice(V, Seen);
        Seen += Inner;
        Seen += Format(V) + '|' + Format(V, 0, 2);
        Check(Seen, 'm:Second|1;m:Second|1;Third|2/Second|1');
    end;

    [Test]
    procedure ByValueManualNeverBound()
    var
        P: Codeunit "MLN Pub";
        M1: Codeunit "MLN Manual";
        M2: Codeunit "MLN Manual";
        Row: Record "MLN Row";
        V: Option First,Second,Third;
        Arr: array[2] of Option First,Second,Third;
        Seen: Text;
    begin
        V := V::Second;
        Seen += ByValueUnbound(V);
        Seen += Format(V) + '|' + Format(V, 0, 2);
        Check(Seen, 'Second|1Second|1');
    end;

    [Test]
    procedure ByValueNotTaken()
    var
        P: Codeunit "MLN Pub";
        M1: Codeunit "MLN Manual";
        M2: Codeunit "MLN Manual";
        Row: Record "MLN Row";
        V: Option First,Second,Third;
        Arr: array[2] of Option First,Second,Third;
        Seen: Text;
    begin
        V := V::Second;
        Seen += ByValueStatic(V);
        Seen += Format(V) + '|' + Format(V, 0, 2);
        Check(Seen, 's:Second|1;Third|2Second|1');
    end;

    [Test]
    procedure GlobalWrite()
    var
        P: Codeunit "MLN Pub";
        M1: Codeunit "MLN Manual";
        M2: Codeunit "MLN Manual";
        Row: Record "MLN Row";
        V: Option First,Second,Third;
        Arr: array[2] of Option First,Second,Third;
        Seen: Text;
    begin
        V := V::Second;
        G := G::Second;
        P.ES(G, 2, Seen);
        Seen += Format(G) + '|' + Format(G, 0, 2);
        Check(Seen, 's:Second|1;Third|2');
    end;

    [Test]
    procedure VarParamWrite()
    var
        P: Codeunit "MLN Pub";
        M1: Codeunit "MLN Manual";
        M2: Codeunit "MLN Manual";
        Row: Record "MLN Row";
        V: Option First,Second,Third;
        Arr: array[2] of Option First,Second,Third;
        Seen: Text;
    begin
        V := V::Second;
        VarCaller(V, Seen);
        Seen += Format(V) + '|' + Format(V, 0, 2);
        Check(Seen, 's:Second|1;Third|2');
    end;

    [Test]
    procedure NamedReturnWrite()
    var
        P: Codeunit "MLN Pub";
        M1: Codeunit "MLN Manual";
        M2: Codeunit "MLN Manual";
        Row: Record "MLN Row";
        V: Option First,Second,Third;
        Arr: array[2] of Option First,Second,Third;
        Seen: Text;
    begin
        V := V::Second;
        V := Named(Seen);
        Seen += Format(V) + '|' + Format(V, 0, 2);
        Check(Seen, 's:Second|1;Third|2');
    end;

    [Test]
    procedure LocalFieldWrite()
    var
        P: Codeunit "MLN Pub";
        M1: Codeunit "MLN Manual";
        M2: Codeunit "MLN Manual";
        Row: Record "MLN Row";
        V: Option First,Second,Third;
        Arr: array[2] of Option First,Second,Third;
        Seen: Text;
    begin
        V := V::Second;
        Row.Opt := Row.Opt::Second;
        P.ES(Row.Opt, 2, Seen);
        Seen += Format(Row.Opt) + '|' + Format(Row.Opt, 0, 2);
        Check(Seen, 's:Second|1;Third|2');
    end;

    [Test]
    procedure LocalElementWrite()
    var
        P: Codeunit "MLN Pub";
        M1: Codeunit "MLN Manual";
        M2: Codeunit "MLN Manual";
        Row: Record "MLN Row";
        V: Option First,Second,Third;
        Arr: array[2] of Option First,Second,Third;
        Seen: Text;
    begin
        V := V::Second;
        Arr[2] := Arr[2]::Second;
        P.ES(Arr[2], 3, Seen);
        Seen += Format(Arr[2]) + '|' + Format(Arr[2], 0, 2);
        Check(Seen, 's:Second|1;7|7');
    end;

    [Test]
    procedure GlobalFieldWrite()
    var
        P: Codeunit "MLN Pub";
        M1: Codeunit "MLN Manual";
        M2: Codeunit "MLN Manual";
        Row: Record "MLN Row";
        V: Option First,Second,Third;
        Arr: array[2] of Option First,Second,Third;
        Seen: Text;
    begin
        V := V::Second;
        GRow.Opt := GRow.Opt::Second;
        P.ES(GRow.Opt, 2, Seen);
        Seen += Format(GRow.Opt) + '|' + Format(GRow.Opt, 0, 2);
        Check(Seen, 's:Second|1;Third|2');
    end;

    [Test]
    procedure GlobalFieldWritePast()
    var
        P: Codeunit "MLN Pub";
        M1: Codeunit "MLN Manual";
        M2: Codeunit "MLN Manual";
        Row: Record "MLN Row";
        V: Option First,Second,Third;
        Arr: array[2] of Option First,Second,Third;
        Seen: Text;
    begin
        V := V::Second;
        GRow.Opt := GRow.Opt::Second;
        P.ES(GRow.Opt, 3, Seen);
        Seen += Format(GRow.Opt) + '|' + Format(GRow.Opt, 0, 2);
        Check(Seen, 's:Second|1;7|7');
    end;

    [Test]
    procedure ErrorAfterWrite()
    var
        P: Codeunit "MLN Pub";
        M1: Codeunit "MLN Manual";
        M2: Codeunit "MLN Manual";
        Row: Record "MLN Row";
        V: Option First,Second,Third;
        Arr: array[2] of Option First,Second,Third;
        Seen: Text;
    begin
        V := V::Second;
        BindSubscription(M1);
        asserterror P.EM(V, 9, Seen);
        Seen += Format(V) + '|' + Format(V, 0, 2);
        Check(Seen, 'm:Second|1;Third|2');
    end;

    [Test]
    procedure PublisherWithMembersOtherListManualBound()
    var
        P: Codeunit "MLN Pub";
        M1: Codeunit "MLN Manual";
        M2: Codeunit "MLN Manual";
        Row: Record "MLN Row";
        V: Option First,Second,Third;
        Arr: array[2] of Option First,Second,Third;
        Seen: Text;
    begin
        V := V::Second;
        BindSubscription(M1);
        Other := Other::B;
        P.EW(Other, 2, Seen);
        Seen += Format(Other, 0, 2);
        Check(Seen, 'm:Second|1;2');
    end;


    local procedure Twice(V: Option First,Second,Third; var Seen: Text): Text
    var
        P: Codeunit "MLN Pub";
        M1: Codeunit "MLN Manual";
    begin
        BindSubscription(M1);
        P.EM(V, 0, Seen);
        P.EM(V, 2, Seen);
        exit(Format(V) + '|' + Format(V, 0, 2) + '/');
    end;

    local procedure ByValueUnbound(V: Option First,Second,Third): Text
    var
        P: Codeunit "MLN Pub";
        Seen: Text;
    begin
        P.EM(V, 2, Seen);
        exit(Seen + Format(V) + '|' + Format(V, 0, 2));
    end;

    local procedure ByValueStatic(V: Option First,Second,Third): Text
    var
        P: Codeunit "MLN Pub";
        Seen: Text;
    begin
        P.ES(V, 2, Seen);
        exit(Seen + Format(V) + '|' + Format(V, 0, 2));
    end;

    local procedure VarCaller(var V: Option First,Second,Third; var Seen: Text)
    var
        P: Codeunit "MLN Pub";
    begin
        P.ES(V, 2, Seen);
    end;

    local procedure Named(var Seen: Text) V: Option First,Second,Third
    var
        P: Codeunit "MLN Pub";
    begin
        V := V::Second;
        P.ES(V, 2, Seen);
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('%1', Actual);
    end;

    // Issue 11444, round 2: what the variable shows reaches the subscriber (corpus pull request 2651, `Captions_MP_*`,
    // `Places_MP`, `Hop_Numbers`, `Table_*_mp`).
    [Test]
    procedure CaptionFieldDirect()
    var
        P: Codeunit "MLN Pub";
        Row: Record "MLN Row";
        Seen: Text;
    begin
        Row.Cap := Row.Cap::Second;
        P.ES(Row.Cap, 2, Seen);
        Check(Seen + Format(Row.Cap) + '|' + Format(Row.Cap, 0, 2), 's:Two|1;Three|2');
    end;

    [Test]
    procedure HopCaptionField()
    var
        Row: Record "MLN Row";
        Seen: Text;
    begin
        Row.Cap := Row.Cap::Second;
        VarCaller(Row.Cap, Seen);
        Check(Seen + Format(Row.Cap) + '|' + Format(Row.Cap, 0, 2), 's:Two|1;Three|2');
    end;

    [Test]
    procedure HopTwiceModifiedCaptionField()
    var
        Row: Record "MLN Row";
        Seen: Text;
    begin
        Row.ModCap := Row.ModCap::Second;
        VarCallerTwice(Row.ModCap, Seen);
        Check(Seen + Format(Row.ModCap) + '|' + Format(Row.ModCap, 0, 2), 's:Two|1;Three|2');
    end;

    [Test]
    procedure ByValueCaptionField()
    var
        Row: Record "MLN Row";
    begin
        Row.Cap := Row.Cap::Second;
        Check(ByValueStatic(Row.Cap) + Format(Row.Cap), 's:Second|1;Third|2Two');
    end;

    [Test]
    procedure TemporaryFieldWrite()
    var
        P: Codeunit "MLN Pub";
        Row: Record "MLN Row" temporary;
        Seen: Text;
    begin
        Row.Opt := Row.Opt::Second;
        P.ES(Row.Opt, 4, Seen);
        Check(Seen + Format(Row.Opt, 0, 2), 's:Second|1;-1');
    end;

    [Test]
    procedure VarArrayElementWrite()
    var
        Arr: array[2] of Option First,Second,Third;
        Seen: Text;
    begin
        Arr[2] := 1;
        Element(Arr, Seen);
        Check(Seen + Format(Arr[2]), 's:Second|1;Third');
    end;

    [Test]
    procedure HopSevenMemberlessLocal()
    var
        V: Option;
        Seen: Text;
    begin
        V := 7;
        VarCaller(V, Seen);
        Check(Seen + Format(V), 's:7|7;2');
    end;

    [Test]
    procedure TableProcedureCaller()
    var
        Row: Record "MLN Row";
    begin
        Check(Row.RaiseField(), 's:Second|1;Third|2');
    end;

    [Test]
    procedure ErrorAfterWriteStatic()
    var
        P: Codeunit "MLN Pub";
        Row: Record "MLN Row";
        Seen: Text;
    begin
        Row.Cap := Row.Cap::Second;
        asserterror P.ES(Row.Cap, 9, Seen);
        Check(Seen + Format(Row.Cap), 's:Two|1;Three');
    end;

    // No cell hands a number outside the members directly from a variable with members: refused.
    [Test]
    procedure LocalHoldsSeven()
    var
        P: Codeunit "MLN Pub";
        V: Option First,Second,Third;
        Seen: Text;
    begin
        V := 7;
        P.ES(V, 1, Seen);
        Error('%1after=%2', Seen, Format(V, 0, 2));
    end;

    local procedure VarCallerTwice(var V: Option First,Second,Third; var Seen: Text)
    begin
        VarCaller(V, Seen);
    end;

    local procedure Element(var Arr: array[2] of Option First,Second,Third; var Seen: Text)
    var
        P: Codeunit "MLN Pub";
    begin
        P.ES(Arr[2], 2, Seen);
    end;

    // No corpus cell has a field of an element of a record array: refused.
    [Test]
    procedure RecordArrayElementField()
    var
        P: Codeunit "MLN Pub";
        Rows: array[2] of Record "MLN Row";
        Seen: Text;
    begin
        Rows[1].Opt := Rows[1].Opt::Second;
        P.ES(Rows[1].Opt, 1, Seen);
        Error('%1after=%2', Seen, Format(Rows[1].Opt, 0, 2));
    end;
}
