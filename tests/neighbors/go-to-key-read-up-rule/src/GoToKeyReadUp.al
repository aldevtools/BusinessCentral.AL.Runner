table 56600 "GTK Doc"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; "Posting Date"; Date) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
        key(ByDate; "Posting Date") { }
    }
}

codeunit 56601 "GTK Doc Log"
{
    SingleInstance = true;

    var
        Entries: List of [Text];
        Wanted: Code[20];
        Second: Code[20];
        NextAfter: Boolean;

    procedure Add(Line: Text)
    begin
        Entries.Add(Line);
    end;

    procedure Setup(NewWanted: Code[20]; NewSecond: Code[20]; DoNext: Boolean)
    begin
        Wanted := NewWanted;
        Second := NewSecond;
        NextAfter := DoNext;
        Clear(Entries);
    end;

    procedure WantedNo(): Code[20]
    begin
        exit(Wanted);
    end;

    procedure SecondNo(): Code[20]
    begin
        exit(Second);
    end;

    procedure WantNext(): Boolean
    begin
        exit(NextAfter);
    end;

    procedure Take() Result: Text
    var
        E: Text;
        Prev: Text;
        Cnt: Integer;
    begin
        foreach E in Entries do
            if E = Prev then
                Cnt += 1
            else begin
                Flush(Result, Prev, Cnt);
                Prev := E;
                Cnt := 1;
            end;
        Flush(Result, Prev, Cnt);
        Clear(Entries);
    end;

    local procedure Flush(var Result: Text; E: Text; Cnt: Integer)
    begin
        if Cnt = 0 then
            exit;
        if Result <> '' then
            Result += ',';
        Result += E;
        if Cnt > 1 then
            Result += '*' + Format(Cnt);
    end;
}

page 56602 "GTK Docs Desc"
{
    PageType = List;
    SourceTable = "GTK Doc";
    SourceTableView = sorting("Posting Date") order(descending);
    Editable = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(No; Rec."No.") { ApplicationArea = All; }
                field(PostingDate; Rec."Posting Date") { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "GTK Doc Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "GTK Doc Log";
    begin
        Log.Add('C:' + Rec."No.");
    end;
}

codeunit 56603 "GTK Modal GoToKey Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";

    local procedure Seed(Rows: Integer)
    var
        Doc: Record "GTK Doc";
        i: Integer;
    begin
        Doc.DeleteAll();
        for i := 1 to Rows do begin
            Doc."No." := 'D' + Format(i, 2, '<Integer,2><Filler Character,0>');
            Doc."Posting Date" := 20260101D + i;
            Doc.Insert();
        end;
    end;

    local procedure Pick(Rows: Integer; Wanted: Code[20]; Second: Code[20]; DoNext: Boolean)
    var
        Doc: Record "GTK Doc";
        Log: Codeunit "GTK Doc Log";
    begin
        Seed(Rows);
        Log.Setup(Wanted, Second, DoNext);
        Observer.Observe('RunModal', Format(Page.RunModal(Page::"GTK Docs Desc", Doc)));
        Observer.Observe('picked', Doc."No.");
    end;

    [ModalPageHandler]
    procedure PickHandler(var Docs: TestPage "GTK Docs Desc")
    var
        Log: Codeunit "GTK Doc Log";
    begin
        Observer.Observe('opening log', Log.Take());
        Observer.Observe('GoToKey', Format(Docs.GoToKey(Log.WantedNo())));
        Observer.Observe('GoToKey log', Log.Take());
        Observer.Observe('current', Docs.No.Value());
        if Log.SecondNo() <> '' then begin
            Observer.Observe('GoToKey2', Format(Docs.GoToKey(Log.SecondNo())));
            Observer.Observe('GoToKey2 log', Log.Take());
            Observer.Observe('current2', Docs.No.Value());
        end;
        if Log.WantNext() then begin
            Observer.Observe('Next', Format(Docs.Next()));
            Observer.Observe('Next log', Log.Take());
            Observer.Observe('current3', Docs.No.Value());
        end;
        Docs.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('PickHandler')]
    procedure RunModalGoToKey_Rows20_ToFirst()
    begin
        Pick(20, 'D20', '', false);
        Observer.Expect('opening log', 'R:D01,R:D02,R:D03,R:D04,R:D05,R:D06,R:D07,R:D08,R:D09,R:D10,R:D11,R:D12,R:D13,R:D14,R:D15,R:D16,R:D17,R:D18,R:D19,R:D20,R:D01*3,C:D01');
        Observer.Expect('GoToKey', 'Yes');
        Observer.Expect('GoToKey log', 'R:D20*3,C:D20');
        Observer.Expect('current', 'D20');
        Observer.Expect('RunModal', 'LookupOK');
        Observer.Expect('picked', 'D20');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('PickHandler')]
    procedure RunModalGoToKey_Rows22_ToMissing()
    begin
        Pick(22, 'Z999', '', false);
        Observer.Expect('opening log', 'R:D01,R:D02,R:D03,R:D04,R:D05,R:D06,R:D07,R:D08,R:D09,R:D10,R:D11,R:D12,R:D13,R:D14,R:D15,R:D16,R:D17,R:D18,R:D19,R:D20,R:D21,R:D01*3,C:D01');
        Observer.Expect('GoToKey', 'No');
        Observer.Expect('GoToKey log', 'R:D21,R:D22*3,C:D22,R:D21*3,C:D21,R:D20*3,C:D20,R:D19*3,C:D19,R:D18*3,C:D18,R:D17*3,C:D17,R:D16*3,C:D16,R:D15*3,C:D15,R:D14*3,C:D14,R:D13*3,C:D13,R:D12*3,C:D12,R:D11*3,C:D11,R:D10*3,C:D10,R:D09*3,C:D09,R:D08*3,C:D08,R:D07*3,C:D07,R:D06*3,C:D06,R:D05*3,C:D05,R:D04*3,C:D04,R:D03*3,C:D03,R:D02*3,C:D02,R:D01*3,C:D01');
        Observer.Expect('current', 'D01');
        Observer.Expect('RunModal', 'LookupOK');
        Observer.Expect('picked', 'D01');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('PickHandler')]
    procedure RunModalGoToKey_Rows30_ToFirst()
    begin
        Pick(30, 'D30', '', false);
        Observer.Expect('opening log', 'R:D01,R:D02,R:D03,R:D04,R:D05,R:D06,R:D07,R:D08,R:D09,R:D10,R:D11,R:D12,R:D13,R:D14,R:D15,R:D16,R:D17,R:D18,R:D19,R:D20,R:D21,R:D01*3,C:D01');
        Observer.Expect('GoToKey', 'Yes');
        Observer.Expect('GoToKey log', 'R:D21,R:D22,R:D23,R:D24,R:D25,R:D26,R:D27,R:D28,R:D29,R:D30*3,C:D30');
        Observer.Expect('current', 'D30');
        Observer.Expect('RunModal', 'LookupOK');
        Observer.Expect('picked', 'D30');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('PickHandler')]
    procedure RunModalGoToKey_Rows30_ToD22()
    begin
        Pick(30, 'D22', '', false);
        Observer.Expect('opening log', 'R:D01,R:D02,R:D03,R:D04,R:D05,R:D06,R:D07,R:D08,R:D09,R:D10,R:D11,R:D12,R:D13,R:D14,R:D15,R:D16,R:D17,R:D18,R:D19,R:D20,R:D21,R:D01*3,C:D01');
        Observer.Expect('GoToKey', 'Yes');
        Observer.Expect('GoToKey log', 'R:D21,R:D22,R:D23,R:D24,R:D25,R:D26,R:D27,R:D28,R:D29,R:D30*3,C:D30,R:D29*3,C:D29,R:D28*3,C:D28,R:D27*3,C:D27,R:D26*3,C:D26,R:D25*3,C:D25,R:D24*3,C:D24,R:D23*3,C:D23,R:D22*3,C:D22');
        Observer.Expect('current', 'D22');
        Observer.Expect('RunModal', 'LookupOK');
        Observer.Expect('picked', 'D22');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('PickHandler')]
    procedure RunModalGoToKey_Rows30_ToD21()
    begin
        Pick(30, 'D21', '', false);
        Observer.Expect('opening log', 'R:D01,R:D02,R:D03,R:D04,R:D05,R:D06,R:D07,R:D08,R:D09,R:D10,R:D11,R:D12,R:D13,R:D14,R:D15,R:D16,R:D17,R:D18,R:D19,R:D20,R:D21,R:D01*3,C:D01');
        Observer.Expect('GoToKey', 'Yes');
        Observer.Expect('GoToKey log', 'R:D21,R:D22,R:D23,R:D24,R:D25,R:D26,R:D27,R:D28,R:D29,R:D30*3,C:D30,R:D29*3,C:D29,R:D28*3,C:D28,R:D27*3,C:D27,R:D26*3,C:D26,R:D25*3,C:D25,R:D24*3,C:D24,R:D23*3,C:D23,R:D22*3,C:D22,R:D21*3,C:D21');
        Observer.Expect('current', 'D21');
        Observer.Expect('RunModal', 'LookupOK');
        Observer.Expect('picked', 'D21');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('PickHandler')]
    procedure RunModalGoToKey_Rows41_ToD22()
    begin
        Pick(41, 'D22', '', false);
        Observer.Expect('opening log', 'R:D01,R:D02,R:D03,R:D04,R:D05,R:D06,R:D07,R:D08,R:D09,R:D10,R:D11,R:D12,R:D13,R:D14,R:D15,R:D16,R:D17,R:D18,R:D19,R:D20,R:D21,R:D01*3,C:D01');
        Observer.Expect('GoToKey', 'Yes');
        Observer.Expect('GoToKey log', 'R:D21,R:D22,R:D23,R:D24,R:D25,R:D26,R:D27,R:D28,R:D29,R:D30,R:D31,R:D32,R:D33,R:D34,R:D35,R:D36,R:D37,R:D38,R:D39,R:D40,R:D41*3,C:D41,R:D40*3,C:D40,R:D39*3,C:D39,R:D38*3,C:D38,R:D37*3,C:D37,R:D36*3,C:D36,R:D35*3,C:D35,R:D34*3,C:D34,R:D33*3,C:D33,R:D32*3,C:D32,R:D31*3,C:D31,R:D30*3,C:D30,R:D29*3,C:D29,R:D28*3,C:D28,R:D27*3,C:D27,R:D26*3,C:D26,R:D25*3,C:D25,R:D24*3,C:D24,R:D23*3,C:D23,R:D22*3,C:D22');
        Observer.Expect('current', 'D22');
        Observer.Expect('RunModal', 'LookupOK');
        Observer.Expect('picked', 'D22');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('PickHandler')]
    procedure RunModalGoToKey_Rows45_ToFirst()
    begin
        Pick(45, 'D45', '', false);
        Observer.Expect('opening log', 'R:D01,R:D02,R:D03,R:D04,R:D05,R:D06,R:D07,R:D08,R:D09,R:D10,R:D11,R:D12,R:D13,R:D14,R:D15,R:D16,R:D17,R:D18,R:D19,R:D20,R:D21,R:D01*3,C:D01');
        Observer.Expect('GoToKey', 'Yes');
        Observer.Expect('GoToKey log', 'R:D21,R:D22,R:D23,R:D24,R:D25,R:D26,R:D27,R:D28,R:D29,R:D30,R:D31,R:D32,R:D33,R:D34,R:D35,R:D36,R:D37,R:D38,R:D39,R:D40,R:D41,R:D42,R:D43,R:D44,R:D45*3,C:D45');
        Observer.Expect('current', 'D45');
        Observer.Expect('RunModal', 'LookupOK');
        Observer.Expect('picked', 'D45');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('PickHandler')]
    procedure RunModalGoToKey_Rows60_ToFirst()
    begin
        Pick(60, 'D60', '', false);
        Observer.Expect('opening log', 'R:D01,R:D02,R:D03,R:D04,R:D05,R:D06,R:D07,R:D08,R:D09,R:D10,R:D11,R:D12,R:D13,R:D14,R:D15,R:D16,R:D17,R:D18,R:D19,R:D20,R:D21,R:D01*3,C:D01');
        Observer.Expect('GoToKey', 'Yes');
        Observer.Expect('GoToKey log', 'R:D21,R:D22,R:D23,R:D24,R:D25,R:D26,R:D27,R:D28,R:D29,R:D30,R:D31,R:D32,R:D33,R:D34,R:D35,R:D36,R:D37,R:D38,R:D39,R:D40,R:D41,R:D42,R:D43,R:D44,R:D45,R:D46,R:D47,R:D48,R:D49,R:D50,R:D51,R:D52,R:D53,R:D54,R:D55,R:D56,R:D57,R:D58,R:D59,R:D60*3,C:D60');
        Observer.Expect('current', 'D60');
        Observer.Expect('RunModal', 'LookupOK');
        Observer.Expect('picked', 'D60');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('PickHandler')]
    procedure RunModalGoToKey_Rows62_ToD22()
    begin
        Pick(62, 'D22', '', false);
        Observer.Expect('opening log', 'R:D01,R:D02,R:D03,R:D04,R:D05,R:D06,R:D07,R:D08,R:D09,R:D10,R:D11,R:D12,R:D13,R:D14,R:D15,R:D16,R:D17,R:D18,R:D19,R:D20,R:D21,R:D01*3,C:D01');
        Observer.Expect('GoToKey', 'Yes');
        Observer.Expect('GoToKey log', 'R:D21,R:D22,R:D23,R:D24,R:D25,R:D26,R:D27,R:D28,R:D29,R:D30,R:D31,R:D32,R:D33,R:D34,R:D35,R:D36,R:D37,R:D38,R:D39,R:D40,R:D41,R:D42,R:D43,R:D44,R:D45,R:D46,R:D47,R:D48,R:D49,R:D50,R:D51,R:D52,R:D53,R:D54,R:D55,R:D56,R:D57,R:D58,R:D59,R:D60,R:D61,R:D62*3,C:D62,R:D61*3,C:D61,R:D60*3,C:D60,R:D59*3,C:D59,R:D58*3,C:D58,R:D57*3,C:D57,R:D56*3,C:D56,R:D55*3,C:D55,R:D54*3,C:D54,R:D53*3,C:D53,R:D52*3,C:D52,R:D51*3,C:D51,R:D50*3,C:D50,R:D49*3,C:D49,R:D48*3,C:D48,R:D47*3,C:D47,R:D46*3,C:D46,R:D45*3,C:D45,R:D44*3,C:D44,R:D43*3,C:D43,R:D42*3,C:D42,R:D41*3,C:D41,R:D40*3,C:D40,R:D39*3,C:D39,R:D38*3,C:D38,R:D37*3,C:D37,R:D36*3,C:D36,R:D35*3,C:D35,R:D34*3,C:D34,R:D33*3,C:D33,R:D32*3,C:D32,R:D31*3,C:D31,R:D30*3,C:D30,R:D29*3,C:D29,R:D28*3,C:D28,R:D27*3,C:D27,R:D26*3,C:D26,R:D25*3,C:D25,R:D24*3,C:D24,R:D23*3,C:D23,R:D22*3,C:D22');
        Observer.Expect('current', 'D22');
        Observer.Expect('RunModal', 'LookupOK');
        Observer.Expect('picked', 'D22');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('PickHandler')]
    procedure RunModalGoToKey_Rows100_ToMid()
    begin
        Pick(100, 'D51', '', false);
        Observer.Expect('opening log', 'R:D01,R:D02,R:D03,R:D04,R:D05,R:D06,R:D07,R:D08,R:D09,R:D10,R:D11,R:D12,R:D13,R:D14,R:D15,R:D16,R:D17,R:D18,R:D19,R:D20,R:D21,R:D01*3,C:D01');
        Observer.Expect('GoToKey', 'Yes');
        Observer.Expect('GoToKey log', 'R:D21,R:D22,R:D23,R:D24,R:D25,R:D26,R:D27,R:D28,R:D29,R:D30,R:D31,R:D32,R:D33,R:D34,R:D35,R:D36,R:D37,R:D38,R:D39,R:D40,R:D41,R:D42,R:D43,R:D44,R:D45,R:D46,R:D47,R:D48,R:D49,R:D50,R:D51,R:D52,R:D53,R:D54,R:D55,R:D56,R:D57,R:D58,R:D59,R:D60,R:D61,R:D62,R:D63,R:D64,R:D65,R:D66,R:D67,R:D68,R:D69,R:D70,R:D71,R:D72,R:D73,R:D74,R:D75,R:D76,R:D77,R:D78,R:D79,R:D80,R:D81,R:D82,R:D83,R:D84,R:D85,R:D86,R:D87,R:D88,R:D89,R:D90,R:D91,R:D92,R:D93,R:D94,R:D95,R:D96,R:D97,R:D98,R:D99,R:D***3,C:D**,R:D99*3,C:D99,R:D98*3,C:D98,R:D97*3,C:D97,R:D96*3,C:D96,R:D95*3,C:D95,R:D94*3,C:D94,R:D93*3,C:D93,R:D92*3,C:D92,R:D91*3,C:D91,R:D90*3,C:D90,R:D89*3,C:D89,R:D88*3,C:D88,R:D87*3,C:D87,R:D86*3,C:D86,R:D85*3,C:D85,R:D84*3,C:D84,R:D83*3,C:D83,R:D82*3,C:D82,R:D81*3,C:D81,R:D80*3,C:D80,R:D79*3,C:D79,R:D78*3,C:D78,R:D77*3,C:D77,R:D76*3,C:D76,R:D75*3,C:D75,R:D74*3,C:D74,R:D73*3,C:D73,R:D72*3,C:D72,R:D71*3,C:D71,R:D70*3,C:D70,R:D69*3,C:D69,R:D68*3,C:D68,R:D67*3,C:D67,R:D66*3,C:D66,R:D65*3,C:D65,R:D64*3,C:D64,R:D63*3,C:D63,R:D62*3,C:D62,R:D61*3,C:D61,R:D60*3,C:D60,R:D59*3,C:D59,R:D58*3,C:D58,R:D57*3,C:D57,R:D56*3,C:D56,R:D55*3,C:D55,R:D54*3,C:D54,R:D53*3,C:D53,R:D52*3,C:D52,R:D51*3,C:D51');
        Observer.Expect('current', 'D51');
        Observer.Expect('RunModal', 'LookupOK');
        Observer.Expect('picked', 'D51');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('PickHandler')]
    procedure RunModalGoToKey_Rows30_Last_Then_First()
    begin
        Pick(30, 'D01', 'D30', false);
        Observer.Expect('opening log', 'R:D01,R:D02,R:D03,R:D04,R:D05,R:D06,R:D07,R:D08,R:D09,R:D10,R:D11,R:D12,R:D13,R:D14,R:D15,R:D16,R:D17,R:D18,R:D19,R:D20,R:D21,R:D01*3,C:D01');
        Observer.Expect('GoToKey', 'Yes');
        Observer.Expect('GoToKey log', 'R:D21,R:D22,R:D23,R:D24,R:D25,R:D26,R:D27,R:D28,R:D29,R:D30*3,C:D30,R:D29*3,C:D29,R:D28*3,C:D28,R:D27*3,C:D27,R:D26*3,C:D26,R:D25*3,C:D25,R:D24*3,C:D24,R:D23*3,C:D23,R:D22*3,C:D22,R:D21*3,C:D21,R:D20*3,C:D20,R:D19*3,C:D19,R:D18*3,C:D18,R:D17*3,C:D17,R:D16*3,C:D16,R:D15*3,C:D15,R:D14*3,C:D14,R:D13*3,C:D13,R:D12*3,C:D12,R:D11*3,C:D11,R:D10*3,C:D10,R:D09*3,C:D09,R:D08*3,C:D08,R:D07*3,C:D07,R:D06*3,C:D06,R:D05*3,C:D05,R:D04*3,C:D04,R:D03*3,C:D03,R:D02*3,C:D02,R:D01*3,C:D01');
        Observer.Expect('current', 'D01');
        Observer.Expect('GoToKey2', 'Yes');
        Observer.Expect('GoToKey2 log', 'R:D30*3,C:D30');
        Observer.Expect('current2', 'D30');
        Observer.Expect('RunModal', 'LookupOK');
        Observer.Expect('picked', 'D30');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('PickHandler')]
    procedure RunModalGoToKey_Rows30_First_Then_Last()
    begin
        Pick(30, 'D30', 'D01', false);
        Observer.Expect('opening log', 'R:D01,R:D02,R:D03,R:D04,R:D05,R:D06,R:D07,R:D08,R:D09,R:D10,R:D11,R:D12,R:D13,R:D14,R:D15,R:D16,R:D17,R:D18,R:D19,R:D20,R:D21,R:D01*3,C:D01');
        Observer.Expect('GoToKey', 'Yes');
        Observer.Expect('GoToKey log', 'R:D21,R:D22,R:D23,R:D24,R:D25,R:D26,R:D27,R:D28,R:D29,R:D30*3,C:D30');
        Observer.Expect('current', 'D30');
        Observer.Expect('GoToKey2', 'Yes');
        Observer.Expect('GoToKey2 log', 'R:D29*3,C:D29,R:D28*3,C:D28,R:D27*3,C:D27,R:D26*3,C:D26,R:D25*3,C:D25,R:D24*3,C:D24,R:D23*3,C:D23,R:D22*3,C:D22,R:D21*3,C:D21,R:D20*3,C:D20,R:D19*3,C:D19,R:D18*3,C:D18,R:D17*3,C:D17,R:D16*3,C:D16,R:D15*3,C:D15,R:D14*3,C:D14,R:D13*3,C:D13,R:D12*3,C:D12,R:D11*3,C:D11,R:D10*3,C:D10,R:D09*3,C:D09,R:D08*3,C:D08,R:D07*3,C:D07,R:D06*3,C:D06,R:D05*3,C:D05,R:D04*3,C:D04,R:D03*3,C:D03,R:D02*3,C:D02,R:D01*3,C:D01');
        Observer.Expect('current2', 'D01');
        Observer.Expect('RunModal', 'LookupOK');
        Observer.Expect('picked', 'D01');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('PickHandler')]
    procedure RunModalGoToKey_Rows30_Last_Then_Next()
    begin
        Pick(30, 'D01', '', true);
        Observer.Expect('opening log', 'R:D01,R:D02,R:D03,R:D04,R:D05,R:D06,R:D07,R:D08,R:D09,R:D10,R:D11,R:D12,R:D13,R:D14,R:D15,R:D16,R:D17,R:D18,R:D19,R:D20,R:D21,R:D01*3,C:D01');
        Observer.Expect('GoToKey', 'Yes');
        Observer.Expect('GoToKey log', 'R:D21,R:D22,R:D23,R:D24,R:D25,R:D26,R:D27,R:D28,R:D29,R:D30*3,C:D30,R:D29*3,C:D29,R:D28*3,C:D28,R:D27*3,C:D27,R:D26*3,C:D26,R:D25*3,C:D25,R:D24*3,C:D24,R:D23*3,C:D23,R:D22*3,C:D22,R:D21*3,C:D21,R:D20*3,C:D20,R:D19*3,C:D19,R:D18*3,C:D18,R:D17*3,C:D17,R:D16*3,C:D16,R:D15*3,C:D15,R:D14*3,C:D14,R:D13*3,C:D13,R:D12*3,C:D12,R:D11*3,C:D11,R:D10*3,C:D10,R:D09*3,C:D09,R:D08*3,C:D08,R:D07*3,C:D07,R:D06*3,C:D06,R:D05*3,C:D05,R:D04*3,C:D04,R:D03*3,C:D03,R:D02*3,C:D02,R:D01*3,C:D01');
        Observer.Expect('current', 'D01');
        Observer.Expect('Next', 'No');
        Observer.Expect('Next log', '');
        Observer.Expect('current3', 'D01');
        Observer.Expect('RunModal', 'LookupOK');
        Observer.Expect('picked', 'D01');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('PickHandler')]
    procedure RunModalGoToKey_Rows30_Mid_Then_Next()
    begin
        Pick(30, 'D15', '', true);
        Observer.Expect('opening log', 'R:D01,R:D02,R:D03,R:D04,R:D05,R:D06,R:D07,R:D08,R:D09,R:D10,R:D11,R:D12,R:D13,R:D14,R:D15,R:D16,R:D17,R:D18,R:D19,R:D20,R:D21,R:D01*3,C:D01');
        Observer.Expect('GoToKey', 'Yes');
        Observer.Expect('GoToKey log', 'R:D21,R:D22,R:D23,R:D24,R:D25,R:D26,R:D27,R:D28,R:D29,R:D30*3,C:D30,R:D29*3,C:D29,R:D28*3,C:D28,R:D27*3,C:D27,R:D26*3,C:D26,R:D25*3,C:D25,R:D24*3,C:D24,R:D23*3,C:D23,R:D22*3,C:D22,R:D21*3,C:D21,R:D20*3,C:D20,R:D19*3,C:D19,R:D18*3,C:D18,R:D17*3,C:D17,R:D16*3,C:D16,R:D15*3,C:D15');
        Observer.Expect('current', 'D15');
        Observer.Expect('Next', 'Yes');
        Observer.Expect('Next log', 'R:D14*3,C:D14');
        Observer.Expect('current3', 'D14');
        Observer.Expect('RunModal', 'LookupOK');
        Observer.Expect('picked', 'D14');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('PickHandler')]
    procedure RunModalGoToKey_Rows60_First_Then_Next()
    begin
        Pick(60, 'D60', '', true);
        Observer.Expect('opening log', 'R:D01,R:D02,R:D03,R:D04,R:D05,R:D06,R:D07,R:D08,R:D09,R:D10,R:D11,R:D12,R:D13,R:D14,R:D15,R:D16,R:D17,R:D18,R:D19,R:D20,R:D21,R:D01*3,C:D01');
        Observer.Expect('GoToKey', 'Yes');
        Observer.Expect('GoToKey log', 'R:D21,R:D22,R:D23,R:D24,R:D25,R:D26,R:D27,R:D28,R:D29,R:D30,R:D31,R:D32,R:D33,R:D34,R:D35,R:D36,R:D37,R:D38,R:D39,R:D40,R:D41,R:D42,R:D43,R:D44,R:D45,R:D46,R:D47,R:D48,R:D49,R:D50,R:D51,R:D52,R:D53,R:D54,R:D55,R:D56,R:D57,R:D58,R:D59,R:D60*3,C:D60');
        Observer.Expect('current', 'D60');
        Observer.Expect('Next', 'Yes');
        Observer.Expect('Next log', 'R:D59*3,C:D59');
        Observer.Expect('current3', 'D59');
        Observer.Expect('RunModal', 'LookupOK');
        Observer.Expect('picked', 'D59');
        Observer.Verify();
    end;


    [Test]
    [HandlerFunctions('PickHandler')]
    procedure RunModalGoToKey_Rows30_SecondGoToKeyToTheRowItStandsOn()
    begin
        Pick(30, 'D15', 'D15', false);
        Error('the second GoToKey onto the row the cursor stands on ran');
    end;

    [Test]
    [HandlerFunctions('PickHandler')]
    procedure RunModalGoToKey_Rows30_SecondGoToKeyToAMissingKey()
    begin
        Pick(30, 'D15', 'Z999', false);
        Error('the second GoToKey for a key the view does not have ran');
    end;

    [Test]
    [HandlerFunctions('PickHandler')]
    procedure RunModalGoToKey_Rows30_SecondGoToKeyUpFromTheMiddle()
    begin
        Pick(30, 'D15', 'D20', false);
        Error('the second GoToKey up from a row that is not the last ran');
    end;

    [Test]
    [HandlerFunctions('PreviousHandler')]
    procedure RunModalGoToKey_Rows30_PreviousAfterTheWalk()
    begin
        Pick(30, 'D15', '', false);
        Error('Previous after the walk ran');
    end;

    [Test]
    [HandlerFunctions('FirstHandler')]
    procedure RunModalGoToKey_Rows30_FirstAfterTheWalk()
    begin
        Pick(30, 'D15', '', false);
        Error('First after the walk ran');
    end;

    [ModalPageHandler]
    procedure PreviousHandler(var Docs: TestPage "GTK Docs Desc")
    var
        Log: Codeunit "GTK Doc Log";
    begin
        Observer.Observe('GoToKey', Format(Docs.GoToKey(Log.WantedNo())));
        Observer.Observe('Previous', Format(Docs.Previous()));
        Docs.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure FirstHandler(var Docs: TestPage "GTK Docs Desc")
    var
        Log: Codeunit "GTK Doc Log";
    begin
        Observer.Observe('GoToKey', Format(Docs.GoToKey(Log.WantedNo())));
        Observer.Observe('First', Format(Docs.First()));
        Docs.OK().Invoke();
    end;
}
