// What the controls of a modal Card and ListPlus show for each row, where the page reads other rows after the row it opens on
// (al-runner issue 6924): B1..B3 in the view, the page handed the row in the test name. HV and RV show a page variable that
// OnAfterGetRecord sets (outside and inside the repeater), HE and RE an expression over it, HF a function of the page. A cell
// is `<step>=<Tag>/<header value>/<row value>:<rows OnAfterGetRecord ran for>`. local object: the page shape is what the cells measure.

page 50130 "LT WR3 S CardRep"
{
    PageType = Card;
    SourceTable = "LT WR2 Line";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(OrderNoFld; OrderNo) { ApplicationArea = All; trigger OnValidate() begin Body(); end; }
                field(HV; HeaderTxt) { ApplicationArea = All; Editable = false; }
                field(HE; 'e' + HeaderTxt) { ApplicationArea = All; Editable = false; }
                field(HF; GetHeader()) { ApplicationArea = All; Editable = false; }
                field(HEn; OrderNo) { ApplicationArea = All; Enabled = Odd; }
                field(HVi; OrderNo) { ApplicationArea = All; Visible = Odd; }
                field(HEd; OrderNo) { ApplicationArea = All; Editable = Odd; }
                field(HCap; OrderNo) { ApplicationArea = All; CaptionClass = '3,' + HeaderTxt; }
            }
            repeater(Lines)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
                field("Line No."; Rec."Line No.") { ApplicationArea = All; Editable = false; }
                field(RV; RowTxt) { ApplicationArea = All; Editable = false; }
                field(RE; 'e' + RowTxt) { ApplicationArea = All; Editable = false; }
                field(REn; Rec."Document No.") { ApplicationArea = All; Enabled = Odd; }
                field(REd; Rec."Document No.") { ApplicationArea = All; Editable = Odd; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(SeeAction) { ApplicationArea = All; trigger OnAction() begin Log.Add('S'); end; }
            action(OddAction) { ApplicationArea = All; Enabled = Odd; trigger OnAction() begin Log.Add('O'); end; }
        }
    }

    trigger OnOpenPage()
    begin
        case Cfg.GetPagePos() of
            'first':
                if Rec.FindFirst() then;
            'last':
                if Rec.FindLast() then;
        end;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
        HeaderTxt := Rec.Tag;
        RowTxt := Rec.Tag;
        Odd := Rec."Line No." <> 20000;
    end;

    var
        Log: Codeunit "LT WR2 Log";
        Cfg: Codeunit "LT WR3 Open Cfg";
        OrderNo: Code[20];
        HeaderTxt: Text;
        RowTxt: Text;
        Odd: Boolean;

    local procedure GetHeader(): Text
    begin
        exit('f' + HeaderTxt);
    end;

    local procedure Body()
    begin
        Log.Add('[' + Rec.Tag);
        case Cfg.GetMode() of
            'delcur':
                Rec.Delete();
            'clear':
                Rec.Reset();
            'noupdset':
                HeaderTxt := 'T';
        end;
        if not Cfg.GetMode().StartsWith('noupd') then
            CurrPage.Update(false);
        Log.Add(']' + Rec.Tag);
    end;
}

codeunit 50130 "LT WR3 S CardRep Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "LT WR2 Log";
        Cfg: Codeunit "LT WR3 Open Cfg";
        Out: Text;
        Mode: Text;
        Walk: Text;
        Prop: Text;

    [Test]
    [HandlerFunctions('HH')]
    procedure Hand_B3_stay_variable()
    begin
        Cell('hand', 'B3', '', '', 'read', 'V', 'open=B3/B3/B3:B3 B2 B1|ok=B3|res=');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure Hand_B3_stay_expression()
    begin
        Cell('hand', 'B3', '', '', 'read', 'E', 'open=B3/eB3/eB3:B3 B2 B1|ok=B3|res=');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure Hand_B3_stay_function()
    begin
        Cell('hand', 'B3', '', '', 'read', 'F', 'open=B3/fB3:B3 B2 B1|ok=B3|res=');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure Hand_B3_stay_prev_variable()
    begin
        Cell('hand', 'B3', '', 'prev', 'read', 'V', 'open=B3/B3/B3:B3 B2 B1|prev=B2/B2/B2:|ok=B2|res=');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure Hand_B3_stay_prev_expression()
    begin
        Cell('hand', 'B3', '', 'prev', 'read', 'E', 'open=B3/eB3/eB3:B3 B2 B1|prev=B2/eB2/eB2:|ok=B2|res=');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure Hand_B3_stay_prev_function()
    begin
        Cell('hand', 'B3', '', 'prev', 'read', 'F', 'open=B3/fB3:B3 B2 B1|prev=B2/fB2:|ok=B2|res=');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure Hand_B3_stay_next_variable()
    begin
        Cell('hand', 'B3', '', 'next', 'read', 'V', 'open=B3/B3/B3:B3 B2 B1|next no=B3/B3/B3:|ok=B3|res=');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure Hand_B3_stay_next_expression()
    begin
        Cell('hand', 'B3', '', 'next', 'read', 'E', 'open=B3/eB3/eB3:B3 B2 B1|next no=B3/eB3/eB3:|ok=B3|res=');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure Hand_B3_stay_next_function()
    begin
        Cell('hand', 'B3', '', 'next', 'read', 'F', 'open=B3/fB3:B3 B2 B1|next no=B3/fB3:|ok=B3|res=');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure Hand_B3_last_variable()
    begin
        Cell('hand', 'B3', 'last', '', 'read', 'V', 'open=B3/B3/B3:B3 B2 B1|ok=B3|res=');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure Hand_B3_last_expression()
    begin
        Cell('hand', 'B3', 'last', '', 'read', 'E', 'open=B3/eB3/eB3:B3 B2 B1|ok=B3|res=');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure Hand_B3_last_function()
    begin
        Cell('hand', 'B3', 'last', '', 'read', 'F', 'open=B3/fB3:B3 B2 B1|ok=B3|res=');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure Hand_B3_last_prev_variable()
    begin
        Cell('hand', 'B3', 'last', 'prev', 'read', 'V', 'open=B3/B3/B3:B3 B2 B1|prev=B2/B2/B2:|ok=B2|res=');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure Hand_B3_last_prev_expression()
    begin
        Cell('hand', 'B3', 'last', 'prev', 'read', 'E', 'open=B3/eB3/eB3:B3 B2 B1|prev=B2/eB2/eB2:|ok=B2|res=');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure Hand_B3_last_prev_function()
    begin
        Cell('hand', 'B3', 'last', 'prev', 'read', 'F', 'open=B3/fB3:B3 B2 B1|prev=B2/fB2:|ok=B2|res=');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure Hand_B3_last_next_variable()
    begin
        Cell('hand', 'B3', 'last', 'next', 'read', 'V', 'open=B3/B3/B3:B3 B2 B1|next no=B3/B3/B3:|ok=B3|res=');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure Hand_B3_last_next_expression()
    begin
        Cell('hand', 'B3', 'last', 'next', 'read', 'E', 'open=B3/eB3/eB3:B3 B2 B1|next no=B3/eB3/eB3:|ok=B3|res=');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure Hand_B3_last_next_function()
    begin
        Cell('hand', 'B3', 'last', 'next', 'read', 'F', 'open=B3/fB3:B3 B2 B1|next no=B3/fB3:|ok=B3|res=');
    end;

    local procedure Cell(Source: Text; Start: Text; Pos: Text; NewWalk: Text; Step: Text; NewProp: Text; Expected: Text)
    var
        TempLine: Record "LT WR2 Line" temporary;
    begin
        Out := '';
        Mode := Step;
        Walk := NewWalk;
        Prop := NewProp;
        Log.Take();
        Cfg.Set(Step, '', Pos);
        Fill(TempLine);
        if Source = 'hand' then
            TempLine.SetRange("Document No.", 'P2');
        TempLine.SetRange(Tag, Start);
        TempLine.FindFirst();
        TempLine.SetRange(Tag);
        if not TryRun(TempLine) then
            Out += '|error ' + GetLastErrorText();
        Out += '|res=' + Log.Take();
        if DelChr(Out, '>', ' ') <> Expected then
            Error('%1 is %2', Step, Out);
    end;

    [TryFunction]
    local procedure TryRun(var TempLine: Record "LT WR2 Line" temporary)
    begin
        Page.RunModal(Page::"LT WR3 S CardRep", TempLine);
    end;

    local procedure Fill(var TempLine: Record "LT WR2 Line" temporary)
    var
        N: Integer;
        Doc: Integer;
    begin
        for Doc := 1 to 2 do
            for N := 1 to 3 do begin
                TempLine.Init();
                TempLine."Document No." := 'P' + Format(Doc);
                TempLine."Line No." := N * 10000;
                TempLine.Tag := CopyStr('AB', Doc, 1) + Format(N);
                TempLine.Insert();
            end;
    end;

    local procedure Shown(var P: TestPage "LT WR3 S CardRep"): Text
    var
        T: Text;
    begin
        T := P.Tag.Value();
        case Prop of
            'V':
                exit(T + '/' + P.HV.Value() + '/' + P.RV.Value());
            'E':
                exit(T + '/' + P.HE.Value() + '/' + P.RE.Value());
            'F':
                exit(T + '/' + P.HF.Value());
            'HEn':
                exit(T + '/' + Format(P.HEn.Enabled(), 0, 9));
            'HVi':
                exit(T + '/' + Format(P.HVi.Visible(), 0, 9));
            'HEd':
                exit(T + '/' + Format(P.HEd.Editable(), 0, 9));
            'HCap':
                exit(T + '/' + P.HCap.Caption());
            'ActEn':
                exit(T + '/' + Format(P.OddAction.Enabled(), 0, 9));
            'REn':
                exit(T + '/' + Format(P.REn.Enabled(), 0, 9));
            'REd':
                exit(T + '/' + Format(P.REd.Editable(), 0, 9));
        end;
        if (P.HV.Value() = T) and (P.HE.Value() = 'e' + T) and (P.HF.Value() = 'f' + T) and (P.RV.Value() = T) and (P.RE.Value() = 'e' + T) then
            exit(T);
        exit(T + '/' + P.HV.Value() + '/' + P.HE.Value() + '/' + P.HF.Value() + '/' + P.RV.Value() + '/' + P.RE.Value());
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "LT WR3 S CardRep")
    begin
        Out += 'open=' + Shown(P) + ':' + Log.Take();
        case Walk of
            'prev':
                if P.Previous() then
                    Out += '|prev=' + Shown(P) + ':' + Log.Take()
                else
                    Out += '|prev no=' + Shown(P) + ':' + Log.Take();
            'next':
                if P.Next() then
                    Out += '|next=' + Shown(P) + ':' + Log.Take()
                else
                    Out += '|next no=' + Shown(P) + ':' + Log.Take();
        end;
        case Mode of
            'read':
                ;
            'act':
                begin
                    P.SeeAction.Invoke();
                    Out += '|act=' + Shown(P) + ':' + Log.Take();
                end;
            else begin
                P.OrderNoFld.SetValue('X');
                Out += '|val=' + Shown(P) + ':' + Log.Take();
            end;
        end;
        P.OK().Invoke();
        Out += '|ok=' + Log.Take();
    end;
}

page 50131 "LT WR3 S LPlusRep"
{
    PageType = ListPlus;
    SourceTable = "LT WR2 Line";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(OrderNoFld; OrderNo) { ApplicationArea = All; trigger OnValidate() begin Body(); end; }
                field(HV; HeaderTxt) { ApplicationArea = All; Editable = false; }
                field(HE; 'e' + HeaderTxt) { ApplicationArea = All; Editable = false; }
                field(HF; GetHeader()) { ApplicationArea = All; Editable = false; }
                field(HEn; OrderNo) { ApplicationArea = All; Enabled = Odd; }
                field(HVi; OrderNo) { ApplicationArea = All; Visible = Odd; }
                field(HEd; OrderNo) { ApplicationArea = All; Editable = Odd; }
                field(HCap; OrderNo) { ApplicationArea = All; CaptionClass = '3,' + HeaderTxt; }
            }
            repeater(Lines)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
                field("Line No."; Rec."Line No.") { ApplicationArea = All; Editable = false; }
                field(RV; RowTxt) { ApplicationArea = All; Editable = false; }
                field(RE; 'e' + RowTxt) { ApplicationArea = All; Editable = false; }
                field(REn; Rec."Document No.") { ApplicationArea = All; Enabled = Odd; }
                field(REd; Rec."Document No.") { ApplicationArea = All; Editable = Odd; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(SeeAction) { ApplicationArea = All; trigger OnAction() begin Log.Add('S'); end; }
            action(OddAction) { ApplicationArea = All; Enabled = Odd; trigger OnAction() begin Log.Add('O'); end; }
        }
    }

    trigger OnOpenPage()
    begin
        case Cfg.GetPagePos() of
            'first':
                if Rec.FindFirst() then;
            'last':
                if Rec.FindLast() then;
        end;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
        HeaderTxt := Rec.Tag;
        RowTxt := Rec.Tag;
        Odd := Rec."Line No." <> 20000;
    end;

    var
        Log: Codeunit "LT WR2 Log";
        Cfg: Codeunit "LT WR3 Open Cfg";
        OrderNo: Code[20];
        HeaderTxt: Text;
        RowTxt: Text;
        Odd: Boolean;

    local procedure GetHeader(): Text
    begin
        exit('f' + HeaderTxt);
    end;

    local procedure Body()
    begin
        Log.Add('[' + Rec.Tag);
        case Cfg.GetMode() of
            'delcur':
                Rec.Delete();
            'clear':
                Rec.Reset();
            'noupdset':
                HeaderTxt := 'T';
        end;
        if not Cfg.GetMode().StartsWith('noupd') then
            CurrPage.Update(false);
        Log.Add(']' + Rec.Tag);
    end;
}

codeunit 50131 "LT WR3 S LPlusRep Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "LT WR2 Log";
        Cfg: Codeunit "LT WR3 Open Cfg";
        Out: Text;
        Mode: Text;
        Walk: Text;
        Prop: Text;

    [Test]
    [HandlerFunctions('HH')]
    procedure Hand_B3_stay_variable()
    begin
        Cell('hand', 'B3', '', '', 'read', 'V', 'open=B3/B3/B3:B3 B2 B1|ok=B3|res=');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure Hand_B3_stay_expression()
    begin
        Cell('hand', 'B3', '', '', 'read', 'E', 'open=B3/eB3/eB3:B3 B2 B1|ok=B3|res=');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure Hand_B3_stay_function()
    begin
        Cell('hand', 'B3', '', '', 'read', 'F', 'open=B3/fB3:B3 B2 B1|ok=B3|res=');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure Hand_B3_stay_prev_variable()
    begin
        Cell('hand', 'B3', '', 'prev', 'read', 'V', 'open=B3/B3/B3:B3 B2 B1|prev=B2/B2/B2:|ok=B2|res=');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure Hand_B3_stay_prev_expression()
    begin
        Cell('hand', 'B3', '', 'prev', 'read', 'E', 'open=B3/eB3/eB3:B3 B2 B1|prev=B2/eB2/eB2:|ok=B2|res=');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure Hand_B3_stay_prev_function()
    begin
        Cell('hand', 'B3', '', 'prev', 'read', 'F', 'open=B3/fB3:B3 B2 B1|prev=B2/fB2:|ok=B2|res=');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure Hand_B3_stay_next_variable()
    begin
        Cell('hand', 'B3', '', 'next', 'read', 'V', 'open=B3/B3/B3:B3 B2 B1|next no=B3/B3/B3:|ok=B3|res=');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure Hand_B3_stay_next_expression()
    begin
        Cell('hand', 'B3', '', 'next', 'read', 'E', 'open=B3/eB3/eB3:B3 B2 B1|next no=B3/eB3/eB3:|ok=B3|res=');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure Hand_B3_stay_next_function()
    begin
        Cell('hand', 'B3', '', 'next', 'read', 'F', 'open=B3/fB3:B3 B2 B1|next no=B3/fB3:|ok=B3|res=');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure Hand_B3_last_variable()
    begin
        Cell('hand', 'B3', 'last', '', 'read', 'V', 'open=B3/B3/B3:B3 B2 B1|ok=B3|res=');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure Hand_B3_last_expression()
    begin
        Cell('hand', 'B3', 'last', '', 'read', 'E', 'open=B3/eB3/eB3:B3 B2 B1|ok=B3|res=');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure Hand_B3_last_function()
    begin
        Cell('hand', 'B3', 'last', '', 'read', 'F', 'open=B3/fB3:B3 B2 B1|ok=B3|res=');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure Hand_B3_last_prev_variable()
    begin
        Cell('hand', 'B3', 'last', 'prev', 'read', 'V', 'open=B3/B3/B3:B3 B2 B1|prev=B2/B2/B2:|ok=B2|res=');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure Hand_B3_last_prev_expression()
    begin
        Cell('hand', 'B3', 'last', 'prev', 'read', 'E', 'open=B3/eB3/eB3:B3 B2 B1|prev=B2/eB2/eB2:|ok=B2|res=');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure Hand_B3_last_prev_function()
    begin
        Cell('hand', 'B3', 'last', 'prev', 'read', 'F', 'open=B3/fB3:B3 B2 B1|prev=B2/fB2:|ok=B2|res=');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure Hand_B3_last_next_variable()
    begin
        Cell('hand', 'B3', 'last', 'next', 'read', 'V', 'open=B3/B3/B3:B3 B2 B1|next no=B3/B3/B3:|ok=B3|res=');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure Hand_B3_last_next_expression()
    begin
        Cell('hand', 'B3', 'last', 'next', 'read', 'E', 'open=B3/eB3/eB3:B3 B2 B1|next no=B3/eB3/eB3:|ok=B3|res=');
    end;

    [Test]
    [HandlerFunctions('HH')]
    procedure Hand_B3_last_next_function()
    begin
        Cell('hand', 'B3', 'last', 'next', 'read', 'F', 'open=B3/fB3:B3 B2 B1|next no=B3/fB3:|ok=B3|res=');
    end;

    local procedure Cell(Source: Text; Start: Text; Pos: Text; NewWalk: Text; Step: Text; NewProp: Text; Expected: Text)
    var
        TempLine: Record "LT WR2 Line" temporary;
    begin
        Out := '';
        Mode := Step;
        Walk := NewWalk;
        Prop := NewProp;
        Log.Take();
        Cfg.Set(Step, '', Pos);
        Fill(TempLine);
        if Source = 'hand' then
            TempLine.SetRange("Document No.", 'P2');
        TempLine.SetRange(Tag, Start);
        TempLine.FindFirst();
        TempLine.SetRange(Tag);
        if not TryRun(TempLine) then
            Out += '|error ' + GetLastErrorText();
        Out += '|res=' + Log.Take();
        if DelChr(Out, '>', ' ') <> Expected then
            Error('%1 is %2', Step, Out);
    end;

    [TryFunction]
    local procedure TryRun(var TempLine: Record "LT WR2 Line" temporary)
    begin
        Page.RunModal(Page::"LT WR3 S LPlusRep", TempLine);
    end;

    local procedure Fill(var TempLine: Record "LT WR2 Line" temporary)
    var
        N: Integer;
        Doc: Integer;
    begin
        for Doc := 1 to 2 do
            for N := 1 to 3 do begin
                TempLine.Init();
                TempLine."Document No." := 'P' + Format(Doc);
                TempLine."Line No." := N * 10000;
                TempLine.Tag := CopyStr('AB', Doc, 1) + Format(N);
                TempLine.Insert();
            end;
    end;

    local procedure Shown(var P: TestPage "LT WR3 S LPlusRep"): Text
    var
        T: Text;
    begin
        T := P.Tag.Value();
        case Prop of
            'V':
                exit(T + '/' + P.HV.Value() + '/' + P.RV.Value());
            'E':
                exit(T + '/' + P.HE.Value() + '/' + P.RE.Value());
            'F':
                exit(T + '/' + P.HF.Value());
            'HEn':
                exit(T + '/' + Format(P.HEn.Enabled(), 0, 9));
            'HVi':
                exit(T + '/' + Format(P.HVi.Visible(), 0, 9));
            'HEd':
                exit(T + '/' + Format(P.HEd.Editable(), 0, 9));
            'HCap':
                exit(T + '/' + P.HCap.Caption());
            'ActEn':
                exit(T + '/' + Format(P.OddAction.Enabled(), 0, 9));
            'REn':
                exit(T + '/' + Format(P.REn.Enabled(), 0, 9));
            'REd':
                exit(T + '/' + Format(P.REd.Editable(), 0, 9));
        end;
        if (P.HV.Value() = T) and (P.HE.Value() = 'e' + T) and (P.HF.Value() = 'f' + T) and (P.RV.Value() = T) and (P.RE.Value() = 'e' + T) then
            exit(T);
        exit(T + '/' + P.HV.Value() + '/' + P.HE.Value() + '/' + P.HF.Value() + '/' + P.RV.Value() + '/' + P.RE.Value());
    end;

    [ModalPageHandler]
    procedure HH(var P: TestPage "LT WR3 S LPlusRep")
    begin
        Out += 'open=' + Shown(P) + ':' + Log.Take();
        case Walk of
            'prev':
                if P.Previous() then
                    Out += '|prev=' + Shown(P) + ':' + Log.Take()
                else
                    Out += '|prev no=' + Shown(P) + ':' + Log.Take();
            'next':
                if P.Next() then
                    Out += '|next=' + Shown(P) + ':' + Log.Take()
                else
                    Out += '|next no=' + Shown(P) + ':' + Log.Take();
        end;
        case Mode of
            'read':
                ;
            'act':
                begin
                    P.SeeAction.Invoke();
                    Out += '|act=' + Shown(P) + ':' + Log.Take();
                end;
            else begin
                P.OrderNoFld.SetValue('X');
                Out += '|val=' + Shown(P) + ':' + Log.Take();
            end;
        end;
        P.OK().Invoke();
        Out += '|ok=' + Log.Take();
    end;
}
