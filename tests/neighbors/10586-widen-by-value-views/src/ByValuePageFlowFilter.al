// A FlowFiltered record handed by value to a page's procedure (al-runner issue 13037, corpus PR 3333). The `S` codeunit
// holds the shapes the probe measures; every `N` codeunit holds one neighbor the runner keeps refusing.
table 50100 "FFP Item"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; "Group Code"; Code[10]) { }
        field(3; "Location Filter"; Code[10]) { FieldClass = FlowFilter; }
        field(20; "Variant Filter"; Code[10]) { FieldClass = FlowFilter; }
        field(21; "Third Filter"; Code[10]) { FieldClass = FlowFilter; }
    }
    keys { key(PK; "No.") { } }

    procedure Read(Copy: Record "FFP Item")
    var
        Callee: Codeunit "FFP Callee";
    begin
        Callee.Describe(Copy);
    end;
}

table 50101 "FFP Line"
{
    fields { field(1; "Line No."; Integer) { } }
    keys { key(PK; "Line No.") { } }
}

codeunit 50102 "FFP Callee"
{
    procedure Describe(var R: Record "FFP Item"): Text
    var
        Result: Text;
    begin
        Result := 'f=' + R.GetFilters();
        R.FilterGroup(2);
        Result += ' g2=' + R.GetFilters();
        R.FilterGroup(0);
        exit('n=' + Format(R.Count()) + ' ' + Result + ' grp=' + Format(R.FilterGroup()) + ' key=' + R.CurrentKey() + ' holds=' + R."No.");
    end;

    procedure ByValue(Copy: Record "FFP Item"): Text
    begin
        exit(Describe(Copy));
    end;
}

codeunit 50103 "FFP Log"
{
    SingleInstance = true;

    var
        Mode: Integer;
        Seen: Text;

    procedure Arm(NewMode: Integer) begin Mode := NewMode; Seen := ''; end;
    procedure GetMode(): Integer begin exit(Mode); end;
    procedure Set(NewSeen: Text) begin Seen := NewSeen; end;

    procedure Expect(Want: Text)
    begin
        if Seen <> Want then
            Error('expected [%1] got [%2]', Want, Seen);
    end;
}

page 50104 "FFP Part"
{
    PageType = ListPart;
    SourceTable = "FFP Line";
    SourceTableTemporary = true;

    layout { area(Content) { repeater(Rows) { field("Line No."; Rec."Line No.") { } } } }

    var
        Log: Codeunit "FFP Log";

    procedure Show(Copy: Record "FFP Item")
    var
        Callee: Codeunit "FFP Callee";
    begin
        Log.Set(Callee.Describe(Copy));
    end;

    procedure ShowTwo(Copy: Record "FFP Item"; Extra: Integer)
    begin
        Show(Copy);
    end;

    [Obsolete('neighbor', '1.0')]
    procedure ShowOld(Copy: Record "FFP Item")
    begin
        Show(Copy);
    end;

    [TryFunction]
    procedure TryShow(Copy: Record "FFP Item")
    begin
        Show(Copy);
    end;
}

page 50124 "FFP Stored Part"
{
    PageType = ListPart;
    SourceTable = "FFP Line";

    layout { area(Content) { repeater(Rows) { field("Line No."; Rec."Line No.") { } } } }

    var
        Log: Codeunit "FFP Log";

    procedure Show(Copy: Record "FFP Item")
    var
        Callee: Codeunit "FFP Callee";
    begin
        Log.Set(Callee.Describe(Copy));
    end;
}

page 50105 "FFP Other Card"
{
    PageType = Card;
    SourceTableTemporary = true;
    SourceTable = "FFP Item";

    layout { area(Content) { field("No."; Rec."No.") { } } }

    procedure Show(Copy: Record "FFP Item")
    var
        Callee: Codeunit "FFP Callee";
    begin
        Callee.Describe(Copy);
    end;
}

page 50106 "FFP Card"
{
    PageType = Card;
    SourceTable = "FFP Item";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            field(Pick; Picked)
            {
                trigger OnValidate()
                var
                    OnValidateLocal: Record "FFP Item";
                begin
                    Rec.SetFilter("Location Filter", Picked);
                    if Log.GetMode() = 119 then begin
                        Rec.SetRange("Location Filter");
                        CurrPage.Lines.Page.Show(Rec);
                    end else if Log.GetMode() = 118 then begin
                        OnValidateLocal.SetFilter("Location Filter", 'L1');
                        CurrPage.Lines.Page.Show(OnValidateLocal);
                    end else if Log.GetMode() = 3 then
                        ShowRows()
                    else
                        CurrPage.Lines.Page.Show(Rec);
                end;
            }
            field(Drill; Drilled)
            {
                trigger OnDrillDown()
                begin
                    Rec.SetFilter("Location Filter", 'L1');
                    CurrPage.Lines.Page.Show(Rec);
                end;
            }
            part(Lines; "FFP Part") { }
        }
    }

    trigger OnAfterGetRecord()
    var
        LocalItem: Record "FFP Item";
        Other: Page "FFP Other Card";
        Callee: Codeunit "FFP Callee";
    begin
        case Log.GetMode() of
            1:
                ShowRows();
            2:
                ShowLocal();
            100 .. 200:
                Neighbor();
        end;
    end;

    var
        Log: Codeunit "FFP Log";
        Picked: Code[10];
        Drilled: Code[10];
        GlobalItem: Record "FFP Item";

    local procedure ShowRows()
    begin
        CurrPage.Lines.Page.Show(Rec);
    end;

    local procedure ShowLocal()
    var
        LocalItem: Record "FFP Item";
    begin
        LocalItem.SetFilter("Location Filter", 'L1'); LocalItem.SetFilter("Variant Filter", 'V1'); LocalItem.Get('I1');
        CurrPage.Lines.Page.Show(LocalItem);
    end;

    local procedure PendingLoadFields()
    var
        LocalItem: Record "FFP Item";
    begin
        LocalItem.Get('I1');
        LocalItem.SetFilter("Location Filter", 'L1');
        LocalItem.SetLoadFields("Group Code");
        CurrPage.Lines.Page.Show(LocalItem);
    end;

    [TryFunction]
    local procedure WithAttribute()
    var
        LocalItem: Record "FFP Item";
    begin
        LocalItem.SetFilter("Location Filter", 'L1'); LocalItem.Get('I1');
        CurrPage.Lines.Page.Show(LocalItem);
    end;

    local procedure Neighbor()
    var
        LocalItem: Record "FFP Item";
        Other: Page "FFP Other Card";
        Callee: Codeunit "FFP Callee";
        Stored: Page "FFP Stored Part";
        Variable: Page "FFP Part";
    begin
        LocalItem.SetFilter("Location Filter", 'L1'); LocalItem.Get('I1');
        case Log.GetMode() of
            110:
                begin
                    GlobalItem.SetFilter("Location Filter", 'L1');
                    CurrPage.Lines.Page.Show(GlobalItem);
                end;
            111:
                Stored.Show(LocalItem);
            113:
                begin
                    LocalItem.SetRange("Group Code", '');
                    CurrPage.Lines.Page.Show(LocalItem);
                end;
            114:
                begin
                    LocalItem.SetFilter("Variant Filter", 'V1');
                    LocalItem.SetFilter("Third Filter", 'T1');
                    CurrPage.Lines.Page.Show(LocalItem);
                end;
            115:
                Variable.Show(LocalItem);
            116:
                WithAttribute();
            117:
                begin
                    LocalItem.ReadIsolation := IsolationLevel::UpdLock;
                    CurrPage.Lines.Page.Show(LocalItem);
                end;
            120:
#pragma warning disable AL0432
                CurrPage.Lines.Page.ShowOld(LocalItem);
#pragma warning restore AL0432
            121:
                PendingLoadFields();
            112:
                CurrPage.Lines.Page.ShowTwo(LocalItem, 1);
            101:
                Other.Show(LocalItem);
            102:
                Callee.ByValue(LocalItem);
            103:
                begin
                    LocalItem.SetCurrentKey("Group Code");
                    CurrPage.Lines.Page.Show(LocalItem);
                end;
            104:
                begin
                    LocalItem.FilterGroup(2);
                    LocalItem.SetFilter("Location Filter", 'L2');
                    LocalItem.FilterGroup(0);
                    CurrPage.Lines.Page.Show(LocalItem);
                end;
            105:
                begin
                    LocalItem.Mark(true);
                    CurrPage.Lines.Page.Show(LocalItem);
                end;
            106:
                begin
                    LocalItem.SetLoadFields("Group Code");
                    LocalItem.Get('I1');
                    CurrPage.Lines.Page.Show(LocalItem);
                end;
            107:
                if CurrPage.Lines.Page.TryShow(LocalItem) then;
            108:
                LocalItem.Read(LocalItem);
            109:
                begin
                    xRec.SetFilter("Location Filter", 'L1');
                    CurrPage.Lines.Page.Show(xRec);
                end;
        end;
    end;
}

page 50107 "FFP List"
{
    PageType = List;
    SourceTable = "FFP Item";

    layout { area(Content) { repeater(Rows) { field("No."; Rec."No.") { } } part(Lines; "FFP Part") { } } }

    trigger OnOpenPage()
    begin
        ShowIt();
    end;

    local procedure ShowIt()
    var
        LocalItem: Record "FFP Item";
    begin
        LocalItem.SetFilter("Location Filter", 'L1'); LocalItem.Get('I1');
        CurrPage.Lines.Page.Show(LocalItem);
    end;
}

codeunit 50108 "FFP Helper"
{
    procedure Hand(var LocalItem: Record "FFP Item")
    var
        Part: Page "FFP Part";
    begin
        Part.Show(LocalItem);
    end;
}

codeunit 50110 "FFP S Served"
{
    Subtype = Test;

    var
        Log: Codeunit "FFP Log";

    [Test]
    procedure Served_ProcedureOfOnAfterGetRecord()
    var
        Card: TestPage "FFP Card";
    begin
        Open(1, false, Card);
        Log.Expect('n=5 f= g2= grp=0 key=No. holds=I1');
    end;

    [Test]
    procedure Served_ProcedureOfOnAfterGetRecord_WithNo()
    var
        Card: TestPage "FFP Card";
    begin
        Open(1, true, Card);
        Log.Expect('n=5 f= g2= grp=0 key=No. holds=I1');
    end;

    [Test]
    procedure Served_LocalRecordFromProcedure()
    var
        Card: TestPage "FFP Card";
    begin
        Open(2, false, Card);
        Log.Expect('n=5 f= g2= grp=0 key=No. holds=I1');
    end;

    [Test]
    procedure Served_ProcedureOfOnValidate()
    var
        Card: TestPage "FFP Card";
    begin
        Open(3, true, Card);
        Card.Pick.SetValue('L1');
        Log.Expect('n=5 f= g2= grp=0 key=No. holds=I1');
    end;

    [Test]
    procedure Served_OnValidateDirect()
    var
        Card: TestPage "FFP Card";
    begin
        Open(4, true, Card);
        Card.Pick.SetValue('L1');
        Log.Expect('n=5 f= g2= grp=0 key=No. holds=I1');
    end;

    [Test]
    procedure Served_TestMethodToPageVariable()
    var
        LocalItem: Record "FFP Item";
        Part: Page "FFP Part";
    begin
        Init(0);
        LocalItem.SetFilter("Location Filter", 'L1'); LocalItem.Get('I1');
        Part.Show(LocalItem);
        Log.Expect('n=5 f= g2= grp=0 key=No. holds=I1');
    end;

    local procedure Init(Mode: Integer)
    var
        Item: Record "FFP Item";
    begin
        Item.DeleteAll();
        Item."No." := 'I1'; Item.Insert();
        Item."No." := 'I2'; Item.Insert();
        Item."No." := 'I3'; Item.Insert();
        Item."No." := 'I4'; Item.Insert();
        Item."No." := 'I5'; Item.Insert();
        Log.Arm(Mode);
    end;

    local procedure Open(Mode: Integer; OnNo: Boolean; var Card: TestPage "FFP Card")
    var
        Item: Record "FFP Item";
    begin
        Init(Mode);
        Item.Get('I1');
        Item.SetFilter("Location Filter", 'L1');
        if OnNo then
            Item.SetRange("No.", 'I1');
        Card.Trap();
        Page.Run(Page::"FFP Card", Item);
    end;
}

codeunit 50111 "FFP N Other Page Type"
{
    Subtype = Test;

    var
        Log: Codeunit "FFP Log";

    [Test]
    procedure CalleeOtherPageType_Refused()
    var
        Card: TestPage "FFP Card";
    begin
        Open(101, false, Card);

    end;

    local procedure Init(Mode: Integer)
    var
        Item: Record "FFP Item";
    begin
        Item.DeleteAll();
        Item."No." := 'I1'; Item.Insert();
        Item."No." := 'I2'; Item.Insert();
        Item."No." := 'I3'; Item.Insert();
        Item."No." := 'I4'; Item.Insert();
        Item."No." := 'I5'; Item.Insert();
        Log.Arm(Mode);
    end;

    local procedure Open(Mode: Integer; OnNo: Boolean; var Card: TestPage "FFP Card")
    var
        Item: Record "FFP Item";
    begin
        Init(Mode);
        Item.Get('I1');
        Item.SetFilter("Location Filter", 'L1');
        if OnNo then
            Item.SetRange("No.", 'I1');
        Card.Trap();
        Page.Run(Page::"FFP Card", Item);
    end;
}

codeunit 50112 "FFP N Codeunit Callee"
{
    Subtype = Test;

    var
        Log: Codeunit "FFP Log";

    [Test]
    procedure CalleeCodeunit_AsMain()
    var
        Card: TestPage "FFP Card";
    begin
        Open(102, false, Card);

    end;

    local procedure Init(Mode: Integer)
    var
        Item: Record "FFP Item";
    begin
        Item.DeleteAll();
        Item."No." := 'I1'; Item.Insert();
        Item."No." := 'I2'; Item.Insert();
        Item."No." := 'I3'; Item.Insert();
        Item."No." := 'I4'; Item.Insert();
        Item."No." := 'I5'; Item.Insert();
        Log.Arm(Mode);
    end;

    local procedure Open(Mode: Integer; OnNo: Boolean; var Card: TestPage "FFP Card")
    var
        Item: Record "FFP Item";
    begin
        Init(Mode);
        Item.Get('I1');
        Item.SetFilter("Location Filter", 'L1');
        if OnNo then
            Item.SetRange("No.", 'I1');
        Card.Trap();
        Page.Run(Page::"FFP Card", Item);
    end;
}

codeunit 50113 "FFP N Other Key"
{
    Subtype = Test;

    var
        Log: Codeunit "FFP Log";

    [Test]
    procedure OtherKey_Refused()
    var
        Card: TestPage "FFP Card";
    begin
        Open(103, false, Card);

    end;

    local procedure Init(Mode: Integer)
    var
        Item: Record "FFP Item";
    begin
        Item.DeleteAll();
        Item."No." := 'I1'; Item.Insert();
        Item."No." := 'I2'; Item.Insert();
        Item."No." := 'I3'; Item.Insert();
        Item."No." := 'I4'; Item.Insert();
        Item."No." := 'I5'; Item.Insert();
        Log.Arm(Mode);
    end;

    local procedure Open(Mode: Integer; OnNo: Boolean; var Card: TestPage "FFP Card")
    var
        Item: Record "FFP Item";
    begin
        Init(Mode);
        Item.Get('I1');
        Item.SetFilter("Location Filter", 'L1');
        if OnNo then
            Item.SetRange("No.", 'I1');
        Card.Trap();
        Page.Run(Page::"FFP Card", Item);
    end;
}

codeunit 50114 "FFP N Group 2"
{
    Subtype = Test;

    var
        Log: Codeunit "FFP Log";

    [Test]
    procedure FlowFilterInGroup2_Refused()
    var
        Card: TestPage "FFP Card";
    begin
        Open(104, false, Card);

    end;

    local procedure Init(Mode: Integer)
    var
        Item: Record "FFP Item";
    begin
        Item.DeleteAll();
        Item."No." := 'I1'; Item.Insert();
        Item."No." := 'I2'; Item.Insert();
        Item."No." := 'I3'; Item.Insert();
        Item."No." := 'I4'; Item.Insert();
        Item."No." := 'I5'; Item.Insert();
        Log.Arm(Mode);
    end;

    local procedure Open(Mode: Integer; OnNo: Boolean; var Card: TestPage "FFP Card")
    var
        Item: Record "FFP Item";
    begin
        Init(Mode);
        Item.Get('I1');
        Item.SetFilter("Location Filter", 'L1');
        if OnNo then
            Item.SetRange("No.", 'I1');
        Card.Trap();
        Page.Run(Page::"FFP Card", Item);
    end;
}

codeunit 50115 "FFP N Marks"
{
    Subtype = Test;

    var
        Log: Codeunit "FFP Log";

    [Test]
    procedure Marked_Refused()
    var
        Card: TestPage "FFP Card";
    begin
        Open(105, false, Card);

    end;

    local procedure Init(Mode: Integer)
    var
        Item: Record "FFP Item";
    begin
        Item.DeleteAll();
        Item."No." := 'I1'; Item.Insert();
        Item."No." := 'I2'; Item.Insert();
        Item."No." := 'I3'; Item.Insert();
        Item."No." := 'I4'; Item.Insert();
        Item."No." := 'I5'; Item.Insert();
        Log.Arm(Mode);
    end;

    local procedure Open(Mode: Integer; OnNo: Boolean; var Card: TestPage "FFP Card")
    var
        Item: Record "FFP Item";
    begin
        Init(Mode);
        Item.Get('I1');
        Item.SetFilter("Location Filter", 'L1');
        if OnNo then
            Item.SetRange("No.", 'I1');
        Card.Trap();
        Page.Run(Page::"FFP Card", Item);
    end;
}

codeunit 50116 "FFP N Load Fields"
{
    Subtype = Test;

    var
        Log: Codeunit "FFP Log";

    [Test]
    procedure LoadFieldsAfterRead_Refused()
    var
        Card: TestPage "FFP Card";
    begin
        Open(106, false, Card);

    end;

    local procedure Init(Mode: Integer)
    var
        Item: Record "FFP Item";
    begin
        Item.DeleteAll();
        Item."No." := 'I1'; Item.Insert();
        Item."No." := 'I2'; Item.Insert();
        Item."No." := 'I3'; Item.Insert();
        Item."No." := 'I4'; Item.Insert();
        Item."No." := 'I5'; Item.Insert();
        Log.Arm(Mode);
    end;

    local procedure Open(Mode: Integer; OnNo: Boolean; var Card: TestPage "FFP Card")
    var
        Item: Record "FFP Item";
    begin
        Init(Mode);
        Item.Get('I1');
        Item.SetFilter("Location Filter", 'L1');
        if OnNo then
            Item.SetRange("No.", 'I1');
        Card.Trap();
        Page.Run(Page::"FFP Card", Item);
    end;
}

codeunit 50117 "FFP N Try Callee"
{
    Subtype = Test;

    var
        Log: Codeunit "FFP Log";

    [Test]
    procedure TryFunctionCallee_Refused()
    var
        Card: TestPage "FFP Card";
    begin
        Open(107, false, Card);

    end;

    local procedure Init(Mode: Integer)
    var
        Item: Record "FFP Item";
    begin
        Item.DeleteAll();
        Item."No." := 'I1'; Item.Insert();
        Item."No." := 'I2'; Item.Insert();
        Item."No." := 'I3'; Item.Insert();
        Item."No." := 'I4'; Item.Insert();
        Item."No." := 'I5'; Item.Insert();
        Log.Arm(Mode);
    end;

    local procedure Open(Mode: Integer; OnNo: Boolean; var Card: TestPage "FFP Card")
    var
        Item: Record "FFP Item";
    begin
        Init(Mode);
        Item.Get('I1');
        Item.SetFilter("Location Filter", 'L1');
        if OnNo then
            Item.SetRange("No.", 'I1');
        Card.Trap();
        Page.Run(Page::"FFP Card", Item);
    end;
}

codeunit 50118 "FFP N Table Callee"
{
    Subtype = Test;

    var
        Log: Codeunit "FFP Log";

    [Test]
    procedure TableCallee_Refused()
    var
        Card: TestPage "FFP Card";
    begin
        Open(108, false, Card);

    end;

    local procedure Init(Mode: Integer)
    var
        Item: Record "FFP Item";
    begin
        Item.DeleteAll();
        Item."No." := 'I1'; Item.Insert();
        Item."No." := 'I2'; Item.Insert();
        Item."No." := 'I3'; Item.Insert();
        Item."No." := 'I4'; Item.Insert();
        Item."No." := 'I5'; Item.Insert();
        Log.Arm(Mode);
    end;

    local procedure Open(Mode: Integer; OnNo: Boolean; var Card: TestPage "FFP Card")
    var
        Item: Record "FFP Item";
    begin
        Init(Mode);
        Item.Get('I1');
        Item.SetFilter("Location Filter", 'L1');
        if OnNo then
            Item.SetRange("No.", 'I1');
        Card.Trap();
        Page.Run(Page::"FFP Card", Item);
    end;
}

codeunit 50119 "FFP N XRec"
{
    Subtype = Test;

    var
        Log: Codeunit "FFP Log";

    [Test]
    procedure XRec_Refused()
    var
        Card: TestPage "FFP Card";
    begin
        Open(109, false, Card);

    end;

    local procedure Init(Mode: Integer)
    var
        Item: Record "FFP Item";
    begin
        Item.DeleteAll();
        Item."No." := 'I1'; Item.Insert();
        Item."No." := 'I2'; Item.Insert();
        Item."No." := 'I3'; Item.Insert();
        Item."No." := 'I4'; Item.Insert();
        Item."No." := 'I5'; Item.Insert();
        Log.Arm(Mode);
    end;

    local procedure Open(Mode: Integer; OnNo: Boolean; var Card: TestPage "FFP Card")
    var
        Item: Record "FFP Item";
    begin
        Init(Mode);
        Item.Get('I1');
        Item.SetFilter("Location Filter", 'L1');
        if OnNo then
            Item.SetRange("No.", 'I1');
        Card.Trap();
        Page.Run(Page::"FFP Card", Item);
    end;
}

codeunit 50120 "FFP N DrillDown"
{
    Subtype = Test;

    var
        Log: Codeunit "FFP Log";

    [Test]
    procedure FromOnDrillDown_Refused()
    var
        Card: TestPage "FFP Card";
    begin
        Open(5, false, Card);
        Card.Drill.Drilldown();

    end;

    local procedure Init(Mode: Integer)
    var
        Item: Record "FFP Item";
    begin
        Item.DeleteAll();
        Item."No." := 'I1'; Item.Insert();
        Item."No." := 'I2'; Item.Insert();
        Item."No." := 'I3'; Item.Insert();
        Item."No." := 'I4'; Item.Insert();
        Item."No." := 'I5'; Item.Insert();
        Log.Arm(Mode);
    end;

    local procedure Open(Mode: Integer; OnNo: Boolean; var Card: TestPage "FFP Card")
    var
        Item: Record "FFP Item";
    begin
        Init(Mode);
        Item.Get('I1');
        Item.SetFilter("Location Filter", 'L1');
        if OnNo then
            Item.SetRange("No.", 'I1');
        Card.Trap();
        Page.Run(Page::"FFP Card", Item);
    end;
}

codeunit 50121 "FFP N List Caller"
{
    Subtype = Test;

    var
        Log: Codeunit "FFP Log";

    [Test]
    procedure FromAListPage_Refused()
    var
        List: TestPage "FFP List";
    begin
        Init(0);
        List.OpenView();
    end;

    local procedure Init(Mode: Integer)
    var
        Item: Record "FFP Item";
    begin
        Item.DeleteAll();
        Item."No." := 'I1'; Item.Insert();
        Item."No." := 'I2'; Item.Insert();
        Item."No." := 'I3'; Item.Insert();
        Item."No." := 'I4'; Item.Insert();
        Item."No." := 'I5'; Item.Insert();
        Log.Arm(Mode);
    end;

    local procedure Open(Mode: Integer; OnNo: Boolean; var Card: TestPage "FFP Card")
    var
        Item: Record "FFP Item";
    begin
        Init(Mode);
        Item.Get('I1');
        Item.SetFilter("Location Filter", 'L1');
        if OnNo then
            Item.SetRange("No.", 'I1');
        Card.Trap();
        Page.Run(Page::"FFP Card", Item);
    end;
}

codeunit 50122 "FFP N Helper"
{
    Subtype = Test;

    var
        Log: Codeunit "FFP Log";

    [Test]
    procedure FromACodeunitProcedure_Refused()
    var
        LocalItem: Record "FFP Item";
        Helper: Codeunit "FFP Helper";
    begin
        Init(0);
        LocalItem.SetFilter("Location Filter", 'L1'); LocalItem.Get('I1');
        Helper.Hand(LocalItem);
    end;

    local procedure Init(Mode: Integer)
    var
        Item: Record "FFP Item";
    begin
        Item.DeleteAll();
        Item."No." := 'I1'; Item.Insert();
        Item."No." := 'I2'; Item.Insert();
        Item."No." := 'I3'; Item.Insert();
        Item."No." := 'I4'; Item.Insert();
        Item."No." := 'I5'; Item.Insert();
        Log.Arm(Mode);
    end;

    local procedure Open(Mode: Integer; OnNo: Boolean; var Card: TestPage "FFP Card")
    var
        Item: Record "FFP Item";
    begin
        Init(Mode);
        Item.Get('I1');
        Item.SetFilter("Location Filter", 'L1');
        if OnNo then
            Item.SetRange("No.", 'I1');
        Card.Trap();
        Page.Run(Page::"FFP Card", Item);
    end;
}

codeunit 50123 "FFP N Handler Attribute"
{
    Subtype = Test;

    var
        Log: Codeunit "FFP Log";

    [Test]
    [HandlerFunctions('Never')]
    procedure FromATestWithHandlers_Refused()
    var
        LocalItem: Record "FFP Item";
        Part: Page "FFP Part";
    begin
        Init(0);
        LocalItem.SetFilter("Location Filter", 'L1'); LocalItem.Get('I1');
        Part.Show(LocalItem);
    end;

    [MessageHandler]
    procedure Never(Message: Text[1024])
    begin
    end;

    local procedure Init(Mode: Integer)
    var
        Item: Record "FFP Item";
    begin
        Item.DeleteAll();
        Item."No." := 'I1'; Item.Insert();
        Item."No." := 'I2'; Item.Insert();
        Item."No." := 'I3'; Item.Insert();
        Item."No." := 'I4'; Item.Insert();
        Item."No." := 'I5'; Item.Insert();
        Log.Arm(Mode);
    end;

    local procedure Open(Mode: Integer; OnNo: Boolean; var Card: TestPage "FFP Card")
    var
        Item: Record "FFP Item";
    begin
        Init(Mode);
        Item.Get('I1');
        Item.SetFilter("Location Filter", 'L1');
        if OnNo then
            Item.SetRange("No.", 'I1');
        Card.Trap();
        Page.Run(Page::"FFP Card", Item);
    end;
}

codeunit 50125 "FFP N Global"
{
    Subtype = Test;

    var
        Log: Codeunit "FFP Log";

    [Test]
    procedure Global_Refused()
    var
        Card: TestPage "FFP Card";
    begin
        Open(110, false, Card);

    end;

    local procedure Init(Mode: Integer)
    var
        Item: Record "FFP Item";
    begin
        Item.DeleteAll();
        Item."No." := 'I1'; Item.Insert();
        Item."No." := 'I2'; Item.Insert();
        Item."No." := 'I3'; Item.Insert();
        Item."No." := 'I4'; Item.Insert();
        Item."No." := 'I5'; Item.Insert();
        Log.Arm(Mode);
    end;

    local procedure Open(Mode: Integer; OnNo: Boolean; var Card: TestPage "FFP Card")
    var
        Item: Record "FFP Item";
    begin
        Init(Mode);
        Item.Get('I1');
        Item.SetFilter("Location Filter", 'L1');
        if OnNo then
            Item.SetRange("No.", 'I1');
        Card.Trap();
        Page.Run(Page::"FFP Card", Item);
    end;
}


codeunit 50126 "FFP N Stored Part"
{
    Subtype = Test;

    var
        Log: Codeunit "FFP Log";

    [Test]
    procedure PartNotTemporary_Refused()
    var
        Card: TestPage "FFP Card";
    begin
        Open(111, false, Card);

    end;

    local procedure Init(Mode: Integer)
    var
        Item: Record "FFP Item";
    begin
        Item.DeleteAll();
        Item."No." := 'I1'; Item.Insert();
        Item."No." := 'I2'; Item.Insert();
        Item."No." := 'I3'; Item.Insert();
        Item."No." := 'I4'; Item.Insert();
        Item."No." := 'I5'; Item.Insert();
        Log.Arm(Mode);
    end;

    local procedure Open(Mode: Integer; OnNo: Boolean; var Card: TestPage "FFP Card")
    var
        Item: Record "FFP Item";
    begin
        Init(Mode);
        Item.Get('I1');
        Item.SetFilter("Location Filter", 'L1');
        if OnNo then
            Item.SetRange("No.", 'I1');
        Card.Trap();
        Page.Run(Page::"FFP Card", Item);
    end;
}


codeunit 50127 "FFP N Two Params"
{
    Subtype = Test;

    var
        Log: Codeunit "FFP Log";

    [Test]
    procedure TwoParameters_Refused()
    var
        Card: TestPage "FFP Card";
    begin
        Open(112, false, Card);

    end;

    local procedure Init(Mode: Integer)
    var
        Item: Record "FFP Item";
    begin
        Item.DeleteAll();
        Item."No." := 'I1'; Item.Insert();
        Item."No." := 'I2'; Item.Insert();
        Item."No." := 'I3'; Item.Insert();
        Item."No." := 'I4'; Item.Insert();
        Item."No." := 'I5'; Item.Insert();
        Log.Arm(Mode);
    end;

    local procedure Open(Mode: Integer; OnNo: Boolean; var Card: TestPage "FFP Card")
    var
        Item: Record "FFP Item";
    begin
        Init(Mode);
        Item.Get('I1');
        Item.SetFilter("Location Filter", 'L1');
        if OnNo then
            Item.SetRange("No.", 'I1');
        Card.Trap();
        Page.Run(Page::"FFP Card", Item);
    end;
}


codeunit 50128 "FFP N Test Global"
{
    Subtype = Test;

    var
        Log: Codeunit "FFP Log";
        GlobalItem: Record "FFP Item";

    [Test]
    procedure GlobalFromATestMethod_Refused()
    var
        Part: Page "FFP Part";
    begin
        Init(0);
        GlobalItem.SetFilter("Location Filter", 'L1'); GlobalItem.Get('I1');
        Part.Show(GlobalItem);
    end;

    local procedure Init(Mode: Integer)
    var
        Item: Record "FFP Item";
    begin
        Item.DeleteAll();
        Item."No." := 'I1'; Item.Insert();
        Item."No." := 'I2'; Item.Insert();
        Item."No." := 'I3'; Item.Insert();
        Item."No." := 'I4'; Item.Insert();
        Item."No." := 'I5'; Item.Insert();
        Log.Arm(Mode);
    end;

    local procedure Open(Mode: Integer; OnNo: Boolean; var Card: TestPage "FFP Card")
    var
        Item: Record "FFP Item";
    begin
        Init(Mode);
        Item.Get('I1');
        Item.SetFilter("Location Filter", 'L1');
        if OnNo then
            Item.SetRange("No.", 'I1');
        Card.Trap();
        Page.Run(Page::"FFP Card", Item);
    end;
}


codeunit 50129 "FFP N Other Filter"
{
    Subtype = Test;

    var
        Log: Codeunit "FFP Log";

    [Test]
    procedure FilterOffThePrimaryKey_Refused()
    var
        Card: TestPage "FFP Card";
    begin
        Open(113, false, Card);

    end;

    local procedure Init(Mode: Integer)
    var
        Item: Record "FFP Item";
    begin
        Item.DeleteAll();
        Item."No." := 'I1'; Item.Insert();
        Item."No." := 'I2'; Item.Insert();
        Item."No." := 'I3'; Item.Insert();
        Item."No." := 'I4'; Item.Insert();
        Item."No." := 'I5'; Item.Insert();
        Log.Arm(Mode);
    end;

    local procedure Open(Mode: Integer; OnNo: Boolean; var Card: TestPage "FFP Card")
    var
        Item: Record "FFP Item";
    begin
        Init(Mode);
        Item.Get('I1');
        Item.SetFilter("Location Filter", 'L1');
        if OnNo then
            Item.SetRange("No.", 'I1');
        Card.Trap();
        Page.Run(Page::"FFP Card", Item);
    end;
}


codeunit 50130 "FFP N Three Filters"
{
    Subtype = Test;

    var
        Log: Codeunit "FFP Log";

    [Test]
    procedure ThreeFlowFilters_Refused()
    var
        Card: TestPage "FFP Card";
    begin
        Open(114, false, Card);

    end;

    local procedure Init(Mode: Integer)
    var
        Item: Record "FFP Item";
    begin
        Item.DeleteAll();
        Item."No." := 'I1'; Item.Insert();
        Item."No." := 'I2'; Item.Insert();
        Item."No." := 'I3'; Item.Insert();
        Item."No." := 'I4'; Item.Insert();
        Item."No." := 'I5'; Item.Insert();
        Log.Arm(Mode);
    end;

    local procedure Open(Mode: Integer; OnNo: Boolean; var Card: TestPage "FFP Card")
    var
        Item: Record "FFP Item";
    begin
        Init(Mode);
        Item.Get('I1');
        Item.SetFilter("Location Filter", 'L1');
        if OnNo then
            Item.SetRange("No.", 'I1');
        Card.Trap();
        Page.Run(Page::"FFP Card", Item);
    end;
}


codeunit 50131 "FFP N Card Variable"
{
    Subtype = Test;

    var
        Log: Codeunit "FFP Log";

    [Test]
    procedure PageVariableOfACard_Refused()
    var
        Card: TestPage "FFP Card";
    begin
        Open(115, false, Card);

    end;

    local procedure Init(Mode: Integer)
    var
        Item: Record "FFP Item";
    begin
        Item.DeleteAll();
        Item."No." := 'I1'; Item.Insert();
        Item."No." := 'I2'; Item.Insert();
        Item."No." := 'I3'; Item.Insert();
        Item."No." := 'I4'; Item.Insert();
        Item."No." := 'I5'; Item.Insert();
        Log.Arm(Mode);
    end;

    local procedure Open(Mode: Integer; OnNo: Boolean; var Card: TestPage "FFP Card")
    var
        Item: Record "FFP Item";
    begin
        Init(Mode);
        Item.Get('I1');
        Item.SetFilter("Location Filter", 'L1');
        if OnNo then
            Item.SetRange("No.", 'I1');
        Card.Trap();
        Page.Run(Page::"FFP Card", Item);
    end;
}


codeunit 50132 "FFP N Attribute"
{
    Subtype = Test;

    var
        Log: Codeunit "FFP Log";

    [Test]
    procedure CardProcedureWithAnAttribute_Refused()
    var
        Card: TestPage "FFP Card";
    begin
        Open(116, false, Card);

    end;

    local procedure Init(Mode: Integer)
    var
        Item: Record "FFP Item";
    begin
        Item.DeleteAll();
        Item."No." := 'I1'; Item.Insert();
        Item."No." := 'I2'; Item.Insert();
        Item."No." := 'I3'; Item.Insert();
        Item."No." := 'I4'; Item.Insert();
        Item."No." := 'I5'; Item.Insert();
        Log.Arm(Mode);
    end;

    local procedure Open(Mode: Integer; OnNo: Boolean; var Card: TestPage "FFP Card")
    var
        Item: Record "FFP Item";
    begin
        Init(Mode);
        Item.Get('I1');
        Item.SetFilter("Location Filter", 'L1');
        if OnNo then
            Item.SetRange("No.", 'I1');
        Card.Trap();
        Page.Run(Page::"FFP Card", Item);
    end;
}


codeunit 50133 "FFP N Isolation"
{
    Subtype = Test;

    var
        Log: Codeunit "FFP Log";

    [Test]
    procedure ReadIsolation_Refused()
    var
        Card: TestPage "FFP Card";
    begin
        Open(117, false, Card);

    end;

    local procedure Init(Mode: Integer)
    var
        Item: Record "FFP Item";
    begin
        Item.DeleteAll();
        Item."No." := 'I1'; Item.Insert();
        Item."No." := 'I2'; Item.Insert();
        Item."No." := 'I3'; Item.Insert();
        Item."No." := 'I4'; Item.Insert();
        Item."No." := 'I5'; Item.Insert();
        Log.Arm(Mode);
    end;

    local procedure Open(Mode: Integer; OnNo: Boolean; var Card: TestPage "FFP Card")
    var
        Item: Record "FFP Item";
    begin
        Init(Mode);
        Item.Get('I1');
        Item.SetFilter("Location Filter", 'L1');
        if OnNo then
            Item.SetRange("No.", 'I1');
        Card.Trap();
        Page.Run(Page::"FFP Card", Item);
    end;
}


codeunit 50134 "FFP N OnValidate Local"
{
    Subtype = Test;

    var
        Log: Codeunit "FFP Log";

    [Test]
    procedure LocalFromOnValidate_Refused()
    var
        Card: TestPage "FFP Card";
    begin
        Open(118, false, Card);
        Card.Pick.SetValue('L1');

    end;

    local procedure Init(Mode: Integer)
    var
        Item: Record "FFP Item";
    begin
        Item.DeleteAll();
        Item."No." := 'I1'; Item.Insert();
        Item."No." := 'I2'; Item.Insert();
        Item."No." := 'I3'; Item.Insert();
        Item."No." := 'I4'; Item.Insert();
        Item."No." := 'I5'; Item.Insert();
        Log.Arm(Mode);
    end;

    local procedure Open(Mode: Integer; OnNo: Boolean; var Card: TestPage "FFP Card")
    var
        Item: Record "FFP Item";
    begin
        Init(Mode);
        Item.Get('I1');
        Item.SetFilter("Location Filter", 'L1');
        if OnNo then
            Item.SetRange("No.", 'I1');
        Card.Trap();
        Page.Run(Page::"FFP Card", Item);
    end;
}


codeunit 50135 "FFP N Plain Codeunit"
{
    Subtype = Test;

    var
        Log: Codeunit "FFP Log";

    [Test]
    procedure PlainCodeunitProcedure_Refused()
    begin
        Init(0);
        Hand();
    end;

    local procedure Hand()
    var
        LocalItem: Record "FFP Item";
        Part: Page "FFP Part";
    begin
        LocalItem.SetFilter("Location Filter", 'L1'); LocalItem.Get('I1');
        Part.Show(LocalItem);
    end;

    local procedure Init(Mode: Integer)
    var
        Item: Record "FFP Item";
    begin
        Item.DeleteAll();
        Item."No." := 'I1'; Item.Insert();
        Item."No." := 'I2'; Item.Insert();
        Item."No." := 'I3'; Item.Insert();
        Item."No." := 'I4'; Item.Insert();
        Item."No." := 'I5'; Item.Insert();
        Log.Arm(Mode);
    end;

    local procedure Open(Mode: Integer; OnNo: Boolean; var Card: TestPage "FFP Card")
    var
        Item: Record "FFP Item";
    begin
        Init(Mode);
        Item.Get('I1');
        Item.SetFilter("Location Filter", 'L1');
        if OnNo then
            Item.SetRange("No.", 'I1');
        Card.Trap();
        Page.Run(Page::"FFP Card", Item);
    end;
}

codeunit 50136 "FFP N Obsolete Card"
{
    Subtype = Test;

    var
        Log: Codeunit "FFP Log";

    [Test]
    procedure ObsoleteCalleeFromACard_Refused()
    var
        Card: TestPage "FFP Card";
    begin
        Open(120, false, Card);

    end;

    local procedure Init(Mode: Integer)
    var
        Item: Record "FFP Item";
    begin
        Item.DeleteAll();
        Item."No." := 'I1'; Item.Insert();
        Item."No." := 'I2'; Item.Insert();
        Item."No." := 'I3'; Item.Insert();
        Item."No." := 'I4'; Item.Insert();
        Item."No." := 'I5'; Item.Insert();
        Log.Arm(Mode);
    end;

    local procedure Open(Mode: Integer; OnNo: Boolean; var Card: TestPage "FFP Card")
    var
        Item: Record "FFP Item";
    begin
        Init(Mode);
        Item.Get('I1');
        Item.SetFilter("Location Filter", 'L1');
        if OnNo then
            Item.SetRange("No.", 'I1');
        Card.Trap();
        Page.Run(Page::"FFP Card", Item);
    end;
}


codeunit 50137 "FFP S Follow Up"
{
    Subtype = Test;

    var
        Log: Codeunit "FFP Log";

    [Test]
    procedure Served_NoOnlyFromOnValidate()
    var
        Card: TestPage "FFP Card";
    begin
        Open(119, true, Card);
        Card.Pick.SetValue('L1');
        Log.Expect('n=5 f= g2= grp=0 key=No. holds=I1');

    end;

    [Test]
    procedure Served_ObsoleteCalleeFromATestMethod()
    var
        LocalItem: Record "FFP Item";
        Part: Page "FFP Part";
    begin
        Init(0);
        LocalItem.SetFilter("Location Filter", 'L1'); LocalItem.Get('I1');
#pragma warning disable AL0432
        Part.ShowOld(LocalItem);
#pragma warning restore AL0432
    end;

    local procedure Init(Mode: Integer)
    var
        Item: Record "FFP Item";
    begin
        Item.DeleteAll();
        Item."No." := 'I1'; Item.Insert();
        Item."No." := 'I2'; Item.Insert();
        Item."No." := 'I3'; Item.Insert();
        Item."No." := 'I4'; Item.Insert();
        Item."No." := 'I5'; Item.Insert();
        Log.Arm(Mode);
    end;

    local procedure Open(Mode: Integer; OnNo: Boolean; var Card: TestPage "FFP Card")
    var
        Item: Record "FFP Item";
    begin
        Init(Mode);
        Item.Get('I1');
        Item.SetFilter("Location Filter", 'L1');
        if OnNo then
            Item.SetRange("No.", 'I1');
        Card.Trap();
        Page.Run(Page::"FFP Card", Item);
    end;
}


codeunit 50141 "FFP N Pending Load"
{
    Subtype = Test;

    var
        Log: Codeunit "FFP Log";

    [Test]
    procedure PendingLoadFields_Refused()
    var
        Card: TestPage "FFP Card";
    begin
        Open(121, false, Card);

    end;

    local procedure Init(Mode: Integer)
    var
        Item: Record "FFP Item";
    begin
        Item.DeleteAll();
        Item."No." := 'I1'; Item.Insert();
        Item."No." := 'I2'; Item.Insert();
        Item."No." := 'I3'; Item.Insert();
        Item."No." := 'I4'; Item.Insert();
        Item."No." := 'I5'; Item.Insert();
        Log.Arm(Mode);
    end;

    local procedure Open(Mode: Integer; OnNo: Boolean; var Card: TestPage "FFP Card")
    var
        Item: Record "FFP Item";
    begin
        Init(Mode);
        Item.Get('I1');
        Item.SetFilter("Location Filter", 'L1');
        if OnNo then
            Item.SetRange("No.", 'I1');
        Card.Trap();
        Page.Run(Page::"FFP Card", Item);
    end;
}


codeunit 50138 "FFP N Stored From Test"
{
    Subtype = Test;

    var
        Log: Codeunit "FFP Log";

    [Test]
    procedure StoredPartFromATest_Refused()
    var
        LocalItem: Record "FFP Item";
        Part: Page "FFP Stored Part";
    begin
        Init(0);
        LocalItem.SetFilter("Location Filter", 'L1'); LocalItem.Get('I1');
        Part.Show(LocalItem);
    end;

    local procedure Init(Mode: Integer)
    var
        Item: Record "FFP Item";
    begin
        Item.DeleteAll();
        Item."No." := 'I1'; Item.Insert();
        Item."No." := 'I2'; Item.Insert();
        Item."No." := 'I3'; Item.Insert();
        Item."No." := 'I4'; Item.Insert();
        Item."No." := 'I5'; Item.Insert();
        Log.Arm(Mode);
    end;

    local procedure Open(Mode: Integer; OnNo: Boolean; var Card: TestPage "FFP Card")
    var
        Item: Record "FFP Item";
    begin
        Init(Mode);
        Item.Get('I1');
        Item.SetFilter("Location Filter", 'L1');
        if OnNo then
            Item.SetRange("No.", 'I1');
        Card.Trap();
        Page.Run(Page::"FFP Card", Item);
    end;
}


codeunit 50139 "FFP N Card From Test"
{
    Subtype = Test;

    var
        Log: Codeunit "FFP Log";

    [Test]
    procedure CardCalleeFromATest_Refused()
    var
        LocalItem: Record "FFP Item";
        Part: Page "FFP Other Card";
    begin
        Init(0);
        LocalItem.SetFilter("Location Filter", 'L1'); LocalItem.Get('I1');
        Part.Show(LocalItem);
    end;

    local procedure Init(Mode: Integer)
    var
        Item: Record "FFP Item";
    begin
        Item.DeleteAll();
        Item."No." := 'I1'; Item.Insert();
        Item."No." := 'I2'; Item.Insert();
        Item."No." := 'I3'; Item.Insert();
        Item."No." := 'I4'; Item.Insert();
        Item."No." := 'I5'; Item.Insert();
        Log.Arm(Mode);
    end;

    local procedure Open(Mode: Integer; OnNo: Boolean; var Card: TestPage "FFP Card")
    var
        Item: Record "FFP Item";
    begin
        Init(Mode);
        Item.Get('I1');
        Item.SetFilter("Location Filter", 'L1');
        if OnNo then
            Item.SetRange("No.", 'I1');
        Card.Trap();
        Page.Run(Page::"FFP Card", Item);
    end;
}


codeunit 50140 "FFP N Try From Test"
{
    Subtype = Test;

    var
        Log: Codeunit "FFP Log";

    [Test]
    procedure TryFunctionFromATest_Refused()
    var
        LocalItem: Record "FFP Item";
        Part: Page "FFP Part";
    begin
        Init(0);
        LocalItem.SetFilter("Location Filter", 'L1'); LocalItem.Get('I1');
        if Part.TryShow(LocalItem) then;
    end;

    local procedure Init(Mode: Integer)
    var
        Item: Record "FFP Item";
    begin
        Item.DeleteAll();
        Item."No." := 'I1'; Item.Insert();
        Item."No." := 'I2'; Item.Insert();
        Item."No." := 'I3'; Item.Insert();
        Item."No." := 'I4'; Item.Insert();
        Item."No." := 'I5'; Item.Insert();
        Log.Arm(Mode);
    end;

    local procedure Open(Mode: Integer; OnNo: Boolean; var Card: TestPage "FFP Card")
    var
        Item: Record "FFP Item";
    begin
        Init(Mode);
        Item.Get('I1');
        Item.SetFilter("Location Filter", 'L1');
        if OnNo then
            Item.SetRange("No.", 'I1');
        Card.Trap();
        Page.Run(Page::"FFP Card", Item);
    end;
}

