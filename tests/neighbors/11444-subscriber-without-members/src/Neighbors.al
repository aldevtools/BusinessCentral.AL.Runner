codeunit 78640 "SWM Pub"
{
    [IntegrationEvent(false, false)]
    procedure ES(var Value: Option First,Second,Third; Mode: Integer; var Seen: Text)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure EM(var Value: Option First,Second,Third; Mode: Integer; var Seen: Text)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure EX(var Value: Option First,Second,Third; Mode: Integer; var Seen: Text)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure ET(var Value: Option First,Second,Third; Mode: Integer; var Seen: Text)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure E2(var Value: Option First,Second,Third; Mode: Integer; var Seen: Text)
    begin
    end;

    [BusinessEvent(false)]
    procedure EB(var Value: Option First,Second,Third; Mode: Integer; var Seen: Text)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure EP(var Value: Option First,Second,Third; var Other: Option First,Second,Third; var Seen: Text)
    begin
    end;
}

codeunit 78648 "SWM Outside"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"SWM Pub", 'EB', '', false, false)]
    local procedure HB(var Value: Option; Mode: Integer; var Seen: Text)
    begin
        Seen += 's:' + Format(Value) + '|' + Format(Value, 0, 2) + ';';
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"SWM Pub", 'EP', '', false, false)]
    local procedure HP(var Value: Option; var Seen: Text)
    begin
        Seen += 's:' + Format(Value) + '|' + Format(Value, 0, 2) + ';';
    end;
}

codeunit 78641 "SWM Static"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"SWM Pub", 'ES', '', false, false)]
    local procedure HS(var Value: Option; Mode: Integer; var Seen: Text)
    begin
        Seen += 's:' + Format(Value) + '|' + Format(Value, 0, 2) + ';';
        case Mode of
            2:
                Value := 2;
            3:
                Value := 7;
            9:
                begin
                    Value := 2;
                    Error('after write');
                end;
        end;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"SWM Pub", 'EX', '', false, false)]
    local procedure HX(var Value: Option; Mode: Integer; var Seen: Text)
    begin
        Seen += 's:' + Format(Value) + '|' + Format(Value, 0, 2) + ';';
        case Mode of
            2:
                Value := 2;
            3:
                Value := 7;
            9:
                begin
                    Value := 2;
                    Error('after write');
                end;
        end;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"SWM Pub", 'ET', '', false, false)]
    local procedure HT(Mode: Integer; var Seen: Text)
    begin
        Seen += 'n;';
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"SWM Pub", 'ET', '', false, false)]
    local procedure HT2(var Value: Option; Mode: Integer; var Seen: Text)
    begin
        Seen += 's:' + Format(Value) + '|' + Format(Value, 0, 2) + ';';
        case Mode of
            2:
                Value := 2;
            3:
                Value := 7;
            9:
                begin
                    Value := 2;
                    Error('after write');
                end;
        end;
    end;

}

codeunit 78642 "SWM Manual"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"SWM Pub", 'EM', '', false, false)]
    local procedure HM(var Value: Option; Mode: Integer; var Seen: Text)
    begin
        Seen += 'm:' + Format(Value) + '|' + Format(Value, 0, 2) + ';';
        case Mode of
            2:
                Value := 2;
            3:
                Value := 7;
            9:
                begin
                    Value := 2;
                    Error('after write');
                end;
        end;
    end;

}

codeunit 78643 "SWM Second"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"SWM Pub", 'EX', '', false, false)]
    local procedure HX2(var Value: Option First,Second,Third; Mode: Integer; var Seen: Text)
    begin
        Seen += 'w:' + Format(Value) + '|' + Format(Value, 0, 2) + ';';
        case Mode of
            2:
                Value := 2;
            3:
                Value := 7;
            9:
                begin
                    Value := 2;
                    Error('after write');
                end;
        end;
    end;

}

table 78644 "SWM Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Opt; Option) { OptionMembers = First,Second,Third; }
        field(3; Cap; Option) { OptionMembers = First,Second,Third; OptionCaption = 'One,Two,Three'; }
        field(4; Same; Option) { OptionMembers = First,Second,Third; OptionCaption = 'First,Second,Third'; }
        field(5; Locked; Option) { OptionMembers = First,Second,Third; OptionCaption = 'First,Second,Third', Locked = true; }
        field(6; Ml; Option) { OptionMembers = First,Second,Third; OptionCaptionML = ENU = 'One,Two,Three'; }
        field(7; ModCap; Option) { OptionMembers = First,Second,Third; }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    procedure RaiseField(): Text
    var
        Pub: Codeunit "SWM Pub";
        Seen: Text;
    begin
        Rec.Opt := 1;
        Pub.ES(Rec.Opt, 2, Seen);
        exit(Seen + 'after=' + Format(Rec.Opt));
    end;
}

tableextension 78646 "SWM Row Ext" extends "SWM Row"
{
    fields
    {
        modify(ModCap) { OptionCaption = 'One,Two,Three'; }
    }
}

codeunit 78647 "SWM Two"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"SWM Pub", 'E2', '', false, false)]
    local procedure First(var Value: Option; Mode: Integer; var Seen: Text)
    begin
        Seen += 's:' + Format(Value) + '|' + Format(Value, 0, 2) + ';';
        Value := Mode;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"SWM Pub", 'E2', '', false, false)]
    local procedure Next(var Value: Option; Mode: Integer; var Seen: Text)
    begin
        Seen += 's:' + Format(Value) + '|' + Format(Value, 0, 2) + ';';
        Value := Mode;
    end;
}

codeunit 78649 "SWM Hop Pub"
{
    [BusinessEvent(false)]
    procedure HB(var Value: Option First,Second,Third; Mode: Integer; var Seen: Text)
    begin
    end;

    [InternalEvent(false)]
    procedure HI(var Value: Option First,Second,Third; Mode: Integer; var Seen: Text)
    begin
    end;

    [IntegrationEvent(true, false)]
    procedure HS(var Value: Option First,Second,Third; Mode: Integer; var Seen: Text)
    begin
    end;

    [IntegrationEvent(false, false, true)]
    procedure HX(var Value: Option First,Second,Third; Mode: Integer; var Seen: Text)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure H2(var Value: Option First,Second,Third; var Other: Option First,Second,Third; Mode: Integer; var Seen: Text)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure HT(var Value: Option First,Second,Third; Mode: Integer; var Seen: Text)
    begin
    end;
}

page 78650 "SWM Hop Page"
{
    procedure HopOwnLocal(var Seen: Text) Res: Text
    var
        L: Option;
    begin
        L := 1;
        Hop(L, Seen);
        Res := Format(L);
    end;

    local procedure Hop(var Value: Option First,Second,Third; var Seen: Text)
    begin
        HG(Value, 2, Seen);
    end;

    [IntegrationEvent(false, false)]
    local procedure HG(var Value: Option First,Second,Third; Mode: Integer; var Seen: Text)
    begin
    end;
}

table 78651 "SWM Hop Row"
{
    fields
    {
        field(1; Id; Integer) { }
    }

    procedure Hop(var Value: Option First,Second,Third; Mode: Integer; var Seen: Text)
    var
        Pub: Codeunit "SWM Hop Pub";
    begin
        Pub.HT(Value, Mode, Seen);
    end;
}

codeunit 78652 "SWM Hop Static"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"SWM Hop Pub", 'HB', '', false, false)]
    local procedure OnHB(var Value: Option; Mode: Integer; var Seen: Text)
    begin
        Act(Value, Mode, Seen);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"SWM Hop Pub", 'HI', '', false, false)]
    local procedure OnHI(var Value: Option; Mode: Integer; var Seen: Text)
    begin
        Act(Value, Mode, Seen);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"SWM Hop Pub", 'HS', '', false, false)]
    local procedure OnHS(var Value: Option; Mode: Integer; var Seen: Text)
    begin
        Act(Value, Mode, Seen);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"SWM Hop Pub", 'HX', '', false, false)]
    local procedure OnHX(var Value: Option; Mode: Integer; var Seen: Text)
    begin
        Act(Value, Mode, Seen);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"SWM Hop Pub", 'HT', '', false, false)]
    local procedure OnHT(var Value: Option; Mode: Integer; var Seen: Text)
    begin
        Act(Value, Mode, Seen);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"SWM Hop Pub", 'H2', '', false, false)]
    local procedure OnH2(var Value: Option; Mode: Integer; var Seen: Text)
    begin
        Act(Value, Mode, Seen);
    end;

    [EventSubscriber(ObjectType::Page, Page::"SWM Hop Page", 'HG', '', false, false)]
    local procedure OnHG(var Value: Option; Mode: Integer; var Seen: Text)
    begin
        Act(Value, Mode, Seen);
    end;

    local procedure Act(var Value: Option; Mode: Integer; var Seen: Text)
    begin
        Seen += 's:' + Format(Value) + '|' + Format(Value, 0, 2) + ';';
        if Mode = 2 then
            Value := 2;
    end;
}

codeunit 78645 "SWM Tests"
{
    Subtype = Test;

    var
        G: Option First,Second,Third;
        GRow: Record "SWM Row";

    local procedure Hop(var Value: Option First,Second,Third; Mode: Integer; var Seen: Text)
    var
        Pub: Codeunit "SWM Pub";
    begin
        Pub.ES(Value, Mode, Seen);
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('got %1, expected %2', Actual, Expected);
    end;

    [Test]
    procedure StaticLocalRead()
    var
        Pub: Codeunit "SWM Pub";
        Seen: Text;
        L: Option First,Second,Third;
    begin
        L := 1;
        Pub.ES(L, 1, Seen);
        Check(Seen + 'after=' + Format(L, 0, 2), 's:Second|1;after=1');
    end;

    [Test]
    procedure StaticLocalWrite()
    var
        Pub: Codeunit "SWM Pub";
        Seen: Text;
        L: Option First,Second,Third;
    begin
        L := 1;
        Pub.ES(L, 2, Seen);
        Check(Seen + 'after=' + Format(L, 0, 2), 's:Second|1;after=2');
    end;

    [Test]
    procedure StaticGlobalWrite()
    var
        Pub: Codeunit "SWM Pub";
        Seen: Text;
    begin
        G := 1;
        Pub.ES(G, 2, Seen);
        Check(Seen + 'after=' + Format(G, 0, 2), 's:Second|1;after=2');
    end;

    [Test]
    procedure StaticFieldWrite()
    var
        Pub: Codeunit "SWM Pub";
        Seen: Text;
        Row: Record "SWM Row";
    begin
        Row.Opt := 1;
        Pub.ES(Row.Opt, 2, Seen);
        Check(Seen + 'after=' + Format(Row.Opt, 0, 2), 's:Second|1;after=2');
    end;

    [Test]
    procedure StaticSameCaptionField()
    var
        Pub: Codeunit "SWM Pub";
        Seen: Text;
        Row: Record "SWM Row";
    begin
        Row.Same := 1;
        Pub.ES(Row.Same, 1, Seen);
        Check(Seen + 'after=' + Format(Row.Same, 0, 2), 's:Second|1;after=1');
    end;

    [Test]
    procedure LockedSameCaptionField()
    var
        Pub: Codeunit "SWM Pub";
        Seen: Text;
        Row: Record "SWM Row";
    begin
        Row.Locked := 1;
        Pub.ES(Row.Locked, 1, Seen);
        Check(Seen + 'after=' + Format(Row.Locked, 0, 2), 's:Second|1;after=1');
    end;

    [Test]
    procedure SubscriberWithoutTheParameterBeside()
    var
        Pub: Codeunit "SWM Pub";
        Seen: Text;
        L: Option First,Second,Third;
    begin
        L := 1;
        Pub.ET(L, 2, Seen);
        Check(Seen + 'after=' + Format(L, 0, 2), 'n;s:Second|1;after=2');
    end;

    [Test]
    procedure ManualNeverBound()
    var
        Pub: Codeunit "SWM Pub";
        Seen: Text;
        L: Option First,Second,Third;
    begin
        L := 1;
        Pub.EM(L, 1, Seen);
        Check(Seen + 'after=' + Format(L, 0, 2), 'after=1');
    end;

    [Test]
    procedure ManualBoundThenUnbound()
    var
        Pub: Codeunit "SWM Pub";
        Seen: Text;
        L: Option First,Second,Third;
        Manual: Codeunit "SWM Manual";
    begin
        BindSubscription(Manual);
        UnbindSubscription(Manual);
        L := 1;
        Pub.EM(L, 1, Seen);
        Check(Seen + 'after=' + Format(L, 0, 2), 'after=1');
    end;

    [Test]
    procedure HopLocalWrite()
    var
        Pub: Codeunit "SWM Pub";
        Seen: Text;
        L: Option First,Second,Third;
    begin
        L := 1;
        Hop(L, 2, Seen);
        Check(Seen + 'after=' + Format(L, 0, 2), 's:Second|1;after=2');
    end;

    [Test]
    procedure HopGlobalField()
    var
        Pub: Codeunit "SWM Pub";
        Seen: Text;
    begin
        GRow.Opt := 1;
        Hop(GRow.Opt, 1, Seen);
        Check(Seen + 'after=' + Format(GRow.Opt, 0, 2), 's:Second|1;after=1');
    end;

    [Test]
    procedure HopSameCaptionField()
    var
        Pub: Codeunit "SWM Pub";
        Seen: Text;
        Row: Record "SWM Row";
    begin
        Row.Same := 1;
        Hop(Row.Same, 1, Seen);
        Check(Seen + 'after=' + Format(Row.Same, 0, 2), 's:Second|1;after=1');
    end;

    [Test]
    procedure StaticWritePast()
    var
        Pub: Codeunit "SWM Pub";
        Seen: Text;
        L: Option First,Second,Third;
    begin
        L := 1;
        Pub.ES(L, 3, Seen);
        Check(Seen + 'after=' + Format(L, 0, 2), 's:Second|1;after=7');
    end;

    [Test]
    procedure StaticErrorAfterWrite()
    var
        Pub: Codeunit "SWM Pub";
        Seen: Text;
        L: Option First,Second,Third;
    begin
        L := 1;
        asserterror Pub.ES(L, 9, Seen);
        Check(Seen + 'after=' + Format(L, 0, 2), 's:Second|1;after=2');
    end;

    [Test]
    procedure CaptionField()
    var
        Pub: Codeunit "SWM Pub";
        Seen: Text;
        Row: Record "SWM Row";
    begin
        Row.Cap := 1;
        Pub.ES(Row.Cap, 1, Seen);
        Check(Seen + 'after=' + Format(Row.Cap), 's:Two|1;after=Two');
    end;

    [Test]
    procedure CaptionMlField()
    var
        Pub: Codeunit "SWM Pub";
        Seen: Text;
        Row: Record "SWM Row";
    begin
        Row.Ml := 1;
        Pub.ES(Row.Ml, 1, Seen);
        Error('%1after=%2', Seen, Format(Row.Ml, 0, 2));
    end;

    [Test]
    procedure TwoSubscribersMixedLists()
    var
        Pub: Codeunit "SWM Pub";
        Seen: Text;
        L: Option First,Second,Third;
    begin
        L := 1;
        Pub.EX(L, 1, Seen);
        Error('%1after=%2', Seen, Format(L, 0, 2));
    end;

    [Test]
    procedure ManualBound()
    var
        Pub: Codeunit "SWM Pub";
        Seen: Text;
        L: Option First,Second,Third;
        Manual: Codeunit "SWM Manual";
    begin
        BindSubscription(Manual);
        L := 1;
        Pub.EM(L, 2, Seen);
        Check(Seen + 'after=' + Format(L, 0, 2), 'm:Second|1;after=2');
    end;

    [Test]
    procedure SameCaptionFieldTranslatedLanguage()
    var
        Pub: Codeunit "SWM Pub";
        Seen: Text;
        Row: Record "SWM Row";
    begin
        GlobalLanguage(1043);
        Row.Same := 1;
        Pub.ES(Row.Same, 1, Seen);
        Error('%1after=%2', Seen, Format(Row.Same, 0, 2));
    end;

    [Test]
    procedure HopCaptionField()
    var
        Pub: Codeunit "SWM Pub";
        Seen: Text;
        Row: Record "SWM Row";
    begin
        Row.Cap := 1;
        Hop(Row.Cap, 1, Seen);
        Check(Seen + 'after=' + Format(Row.Cap), 's:Two|1;after=Two');
    end;

    // Corpus pull request 2651: `Captions_WP_*`, `Places_WP`, `Hop_Numbers`, `Table_*_wp`, `Multi_WP`.
    [Test]
    procedure HopTwiceModifiedCaptionField()
    var
        Row: Record "SWM Row";
        Seen: Text;
    begin
        Row.ModCap := 1;
        HopTwice(Row.ModCap, 2, Seen);
        Check(Seen + 'after=' + Format(Row.ModCap), 's:Two|1;after=Three');
    end;

    [Test]
    procedure ByValueCaptionField()
    var
        Row: Record "SWM Row";
        Seen: Text;
    begin
        Row.Cap := 1;
        ByValue(Row.Cap, 2, Seen);
        Check(Seen + 'after=' + Format(Row.Cap), 's:Second|1;after=Two');
    end;

    [Test]
    procedure TemporaryFieldWritePast()
    var
        Pub: Codeunit "SWM Pub";
        Row: Record "SWM Row" temporary;
        Seen: Text;
    begin
        Row.Opt := 1;
        Pub.ES(Row.Opt, 3, Seen);
        Check(Seen + 'after=' + Format(Row.Opt), 's:Second|1;after=7');
    end;

    [Test]
    procedure HopMemberlessSeven()
    var
        L: Option;
        Seen: Text;
    begin
        L := 7;
        Hop(L, 2, Seen);
        Check(Seen + 'after=' + Format(L), 's:7|7;after=2');
    end;

    [Test]
    procedure HopErrorAfterWrite()
    var
        L: Option;
        Seen: Text;
    begin
        L := 1;
        asserterror Hop(L, 9, Seen);
        Check(Seen + 'after=' + Format(L), 's:Second|1;after=2');
    end;

    [Test]
    procedure TableProcedureCaller()
    var
        Row: Record "SWM Row";
    begin
        Check(Row.RaiseField(), 's:Second|1;after=Third');
    end;

    [Test]
    procedure TwoSubscribersWithoutMembers()
    var
        Pub: Codeunit "SWM Pub";
        Row: Record "SWM Row";
        Seen: Text;
    begin
        Row.Opt := 1;
        Pub.E2(Row.Opt, 2, Seen);
        Check(Seen + 'after=' + Format(Row.Opt), 's:Second|1;s:Third|2;after=Third');
    end;

    [Test]
    procedure OtherListManualBound()
    var
        Pub: Codeunit "SWM Pub";
        Manual: Codeunit "SWM Manual";
        Other: Option Alpha,Beta,Gamma;
        Seen: Text;
    begin
        BindSubscription(Manual);
        Other := Other::Beta;
        Pub.EM(Other, 2, Seen);
        Check(Seen + 'after=' + Format(Other), 'm:Second|1;after=Gamma');
    end;

    local procedure HopTwice(var Value: Option First,Second,Third; Mode: Integer; var Seen: Text)
    begin
        Hop(Value, Mode, Seen);
    end;

    local procedure ByValue(Value: Option First,Second,Third; Mode: Integer; var Seen: Text)
    var
        Pub: Codeunit "SWM Pub";
    begin
        Pub.ES(Value, Mode, Seen);
    end;

    // No corpus cell has a field of an element of a record array: refused.
    [Test]
    procedure RecordArrayElementField()
    var
        Pub: Codeunit "SWM Pub";
        Seen: Text;
        Rows: array[2] of Record "SWM Row";
    begin
        Rows[1].Opt := 1;
        Pub.ES(Rows[1].Opt, 1, Seen);
        Error('%1after=%2', Seen, Format(Rows[1].Opt, 0, 2));
    end;

    local procedure VarArrayElement(var A: array[2] of Option First,Second,Third; var Seen: Text)
    var
        Pub: Codeunit "SWM Pub";
    begin
        Pub.ES(A[2], 2, Seen);
    end;

    // No merged cell hands an element of a `var` array parameter (corpus PR 2651 does): flagged.
    [Test]
    procedure VarArrayParamElement()
    var
        A: array[2] of Option First,Second,Third;
        Seen: Text;
    begin
        A[2] := 1;
        VarArrayElement(A, Seen);
        Check(Seen + 'after=' + Format(A[2], 0, 2), 's:Second|1;after=2');
    end;

    local procedure ReturnRow(var Seen: Text) R: Record "SWM Row"
    var
        Pub: Codeunit "SWM Pub";
    begin
        R.Opt := 1;
        Pub.ES(R.Opt, 2, Seen);
    end;

    // No merged cell hands a field of a named return record (corpus PR 2651 does): flagged.
    [Test]
    procedure NamedReturnRecordField()
    var
        Row: Record "SWM Row";
        Seen: Text;
    begin
        Row := ReturnRow(Seen);
        Check(Seen + 'after=' + Format(Row.Opt, 0, 2), 's:Second|1;after=2');
    end;

    local procedure HopBusiness(var Value: Option First,Second,Third; var Seen: Text)
    var
        Pub: Codeunit "SWM Pub";
    begin
        Pub.EB(Value, 1, Seen);
    end;

    [Test]
    procedure HopBusinessEventSeven()
    var
        V: Option First,Second,Third;
        Seen: Text;
    begin
        V := 7;
        HopBusiness(V, Seen);
        Check(Seen + 'after=' + Format(V, 0, 2), 's:7|7;after=7');
    end;

    local procedure HopTwoOptions(var Value: Option First,Second,Third; var Seen: Text)
    var
        Pub: Codeunit "SWM Pub";
        Other: Option First,Second,Third;
    begin
        Pub.EP(Value, Other, Seen);
    end;

    [Test]
    procedure HopSecondOptionSeven()
    var
        V: Option First,Second,Third;
        Seen: Text;
    begin
        V := 7;
        HopTwoOptions(V, Seen);
        Check(Seen + 'after=' + Format(V, 0, 2), 's:7|7;after=7');
    end;

    [Test]
    procedure HopOneStaticBusinessEvent()
    var
        L: Option;
        Seen: Text;
    begin
        L := 1;
        ViaBusinessEvent(L, Seen);
        Check(Seen + 'after=' + Format(L), 's:Second|1;after=2');
    end;

    local procedure ViaBusinessEvent(var Value: Option First,Second,Third; var Seen: Text)
    var
        Pub: Codeunit "SWM Hop Pub";
    begin
        Pub.HB(Value, 2, Seen);
    end;

    [Test]
    procedure HopOneStaticInternalEvent()
    var
        L: Option;
        Seen: Text;
    begin
        L := 1;
        ViaInternalEvent(L, Seen);
        Check(Seen + 'after=' + Format(L), 's:Second|1;after=2');
    end;

    local procedure ViaInternalEvent(var Value: Option First,Second,Third; var Seen: Text)
    var
        Pub: Codeunit "SWM Hop Pub";
    begin
        Pub.HI(Value, 2, Seen);
    end;

    [Test]
    procedure HopOneStaticIncludeSender()
    var
        L: Option;
        Seen: Text;
    begin
        L := 1;
        ViaIncludeSender(L, Seen);
        Check(Seen + 'after=' + Format(L), 's:Second|1;after=2');
    end;

    local procedure ViaIncludeSender(var Value: Option First,Second,Third; var Seen: Text)
    var
        Pub: Codeunit "SWM Hop Pub";
    begin
        Pub.HS(Value, 2, Seen);
    end;

    [Test]
    procedure HopOneStaticIsolated()
    var
        L: Option;
        Seen: Text;
    begin
        L := 1;
        ViaIsolated(L, Seen);
        Check(Seen + 'after=' + Format(L), 's:Second|1;after=2');
    end;

    local procedure ViaIsolated(var Value: Option First,Second,Third; var Seen: Text)
    var
        Pub: Codeunit "SWM Hop Pub";
    begin
        Pub.HX(Value, 2, Seen);
    end;

    [Test]
    procedure HopOneStaticSecondVarOption()
    var
        L: Option;
        Seen: Text;
    begin
        L := 1;
        ViaSecondVarOption(L, Seen);
        Check(Seen + 'after=' + Format(L), 's:Second|1;after=2');
    end;

    local procedure ViaSecondVarOption(var Value: Option First,Second,Third; var Seen: Text)
    var
        Pub: Codeunit "SWM Hop Pub";
        Other: Option First,Second,Third;
    begin
        Pub.H2(Value, Other, 2, Seen);
    end;

    [Test]
    procedure HopOneStaticPagePublisher()
    var
        Pg: Page "SWM Hop Page";
        Seen: Text;
        After: Text;
    begin
        After := Pg.HopOwnLocal(Seen);
        Check(Seen + 'after=' + After, 's:Second|1;after=2');
    end;

    [Test]
    procedure HopOneStaticTableRaiser()
    var
        L: Option;
        Seen: Text;
    begin
        L := 1;
        ViaTableRaiser(L, Seen);
        Check(Seen + 'after=' + Format(L), 's:Second|1;after=2');
    end;

    local procedure ViaTableRaiser(var Value: Option First,Second,Third; var Seen: Text)
    var
        Row: Record "SWM Hop Row";
    begin
        Row.Hop(Value, 2, Seen);
    end;

    [Test]
    procedure HopOneStaticGlobalFieldBusinessEvent()
    var
        Seen: Text;
    begin
        GRow.Opt := 1;
        ViaBusinessEvent(GRow.Opt, Seen);
        Check(Seen + 'after=' + Format(GRow.Opt, 0, 2), 's:Second|1;after=2');
    end;
}
