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
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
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
        Error('%1after=%2', Seen, Format(L, 0, 2));
    end;

    [Test]
    procedure StaticErrorAfterWrite()
    var
        Pub: Codeunit "SWM Pub";
        Seen: Text;
        L: Option First,Second,Third;
    begin
        L := 1;
        Pub.ES(L, 9, Seen);
        Error('%1after=%2', Seen, Format(L, 0, 2));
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
        Error('%1after=%2', Seen, Format(Row.Cap, 0, 2));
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
        Error('%1after=%2', Seen, Format(L, 0, 2));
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
        Error('%1after=%2', Seen, Format(Row.Cap, 0, 2));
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
}
