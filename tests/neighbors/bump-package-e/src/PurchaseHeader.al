// DeleteAll of Purchase Header beside a subscriber of another app. The log reads xRec in the validate of
// "Incoming Document Entry No." that the table's OnDelete runs.
codeunit 50100 "NB PH Log"
{
    SingleInstance = true;

    var
        Lines: Text;

    procedure Reset()
    begin
        Lines := '';
    end;

    procedure Add(Line: Text)
    begin
        Lines += Line + ';';
    end;

    procedure Get(): Text
    begin
        exit(Lines);
    end;
}

codeunit 50101 "NB PH Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"Purchase Header", 'OnAfterValidateEvent', 'Incoming Document Entry No.', false, false)]
    local procedure PHIncomingDoc(var Rec: Record "Purchase Header"; var xRec: Record "Purchase Header")
    var
        Log: Codeunit "NB PH Log";
    begin
        if CopyStr(Rec."No.", 1, 2) <> 'NB' then
            exit;
        Log.Add(Rec."No." + ' x=' + xRec."No." + '|' + xRec."Applies-to ID" + '|' + xRec."Your Reference" + ' xf=' + xRec.GetFilters());
    end;
}

codeunit 50102 "NB PH Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Order(No: Code[20]; AppliesTo: Code[50])
    var
        PH: Record "Purchase Header";
    begin
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := No;
        PH."Applies-to ID" := AppliesTo;
        PH.Insert(false);
    end;

    local procedure Setup(Mode: Text)
    var
        PH: Record "Purchase Header";
        Log: Codeunit "NB PH Log";
        Other: Codeunit "NB Other Mode";
    begin
        PH.SetFilter("No.", 'NB*');
        PH.DeleteAll(false);
        Order('NB1', 'A1');
        Order('NB2', 'A2');
        Log.Reset();
        Other.Set(Mode);
    end;

    local procedure RunFiltered(Mode: Text)
    var
        PH: Record "Purchase Header";
    begin
        Setup(Mode);
        PH.SetFilter("No.", 'NB*');
        PH."Your Reference" := 'CALLD';
        PH.DeleteAll(true);
        Check('NB1 x=NB1|A1| xf=No.: NB*;NB2 x=NB2|A2| xf=No.: NB*;');
    end;

    local procedure Check(Expected: Text)
    var
        Log: Codeunit "NB PH Log";
        Other: Codeunit "NB Other Mode";
    begin
        Other.Set('');
        if Log.Get() <> Expected then
            Error('log: %1', Log.Get());
    end;

    [Test]
    procedure PH_IdleSubscriber()
    begin
        RunFiltered('');
    end;

    [Test]
    procedure PH_ReadingSubscriber()
    begin
        RunFiltered('read');
    end;

    [Test]
    procedure PH_AssigningSubscriber()
    begin
        RunFiltered('assign');
    end;

    [Test]
    procedure PH_ValidatingSubscriber()
    begin
        RunFiltered('validate');
    end;

    [Test]
    procedure PH_GetFiltersSubscriber()
    begin
        RunFiltered('getfilters');
    end;

    [Test]
    procedure PH_IdleSubscriber_SetRangeCaller()
    var
        PH: Record "Purchase Header";
    begin
        Setup('');
        PH.SetRange("No.", 'NB1', 'NB2');
        PH."Your Reference" := 'CALLD';
        PH.DeleteAll(true);
        Check('NB1 x=NB1|A1| xf=No.: NB1..NB2;NB2 x=NB2|A2| xf=No.: NB1..NB2;');
    end;

    [Test]
    procedure PH_IdleSubscriber_Temporary()
    var
        PH: Record "Purchase Header" temporary;
        Log: Codeunit "NB PH Log";
    begin
        Log.Reset();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'NB1';
        PH.Insert(false);
        PH.SetFilter("No.", 'NB*');
        PH."Your Reference" := 'CALLD';
        PH.DeleteAll(true);
        Check('NB1 x=NB1|| xf=No.: NB*;');
    end;
}
