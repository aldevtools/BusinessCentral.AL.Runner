// The repeater's Editable = false decides in either property order (FreezeColumn, or IndentationColumn with ShowAsTree,
// written before or after it). Expected values: BC 28.5 standalone probe.
table 63000 "R9 Order Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Grp; Code[10]) { }
        field(4; Num; Integer) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

page 63000 "R9 W NF"
{
    PageType = Worksheet;
    SourceTable = "R9 Order Row";
    ApplicationArea = All;
    layout { area(Content) { repeater(Rows) { Editable = false; FreezeColumn = "Code"; field("Code"; Rec."Code") { ApplicationArea = All; } field(Grp; Rec.Grp) { ApplicationArea = All; } } } }
}

page 63001 "R9 W FN"
{
    PageType = Worksheet;
    SourceTable = "R9 Order Row";
    ApplicationArea = All;
    layout { area(Content) { repeater(Rows) { FreezeColumn = "Code"; Editable = false; field("Code"; Rec."Code") { ApplicationArea = All; } field(Grp; Rec.Grp) { ApplicationArea = All; } } } }
}

page 63002 "R9 W NI"
{
    PageType = Worksheet;
    SourceTable = "R9 Order Row";
    ApplicationArea = All;
    layout { area(Content) { repeater(Rows) { Editable = false; IndentationColumn = Rec.Num; ShowAsTree = true; field("Code"; Rec."Code") { ApplicationArea = All; } field(Grp; Rec.Grp) { ApplicationArea = All; } } } }
}

page 63003 "R9 W IN"
{
    PageType = Worksheet;
    SourceTable = "R9 Order Row";
    ApplicationArea = All;
    layout { area(Content) { repeater(Rows) { IndentationColumn = Rec.Num; ShowAsTree = true; Editable = false; field("Code"; Rec."Code") { ApplicationArea = All; } field(Grp; Rec.Grp) { ApplicationArea = All; } } } }
}

codeunit 63000 "R9 W Order Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Got: Text;

    local procedure Seed(var Row: Record "R9 Order Row")
    begin
        Row.DeleteAll();
        Row.Init();
        Row."Code" := 'A';
        Row.Name := 'stored';
        Row.Grp := 'C';
        Row.Insert();
        Commit();
        Row.Get('A');
        Row.SetRange(Grp, 'C');
        Row.Name := 'caller';
    end;

    local procedure LeaveView()
    var
        Row: Record "R9 Order Row";
    begin
        Row.Get('A');
        Row.Grp := 'X';
        Row.Modify();
    end;

    local procedure Show(Row: Record "R9 Order Row"): Text
    begin
        exit(Row."Code" + '/' + Row.Name + '/' + Row.Grp);
    end;

    local procedure Expect(Want: Text; Have: Text)
    begin
        if Want <> Have then
            Error('OBS want %1 have %2', Want, Have);
    end;

    [Test]
    [HandlerFunctions('E_W_NF')]
    procedure Empty_W_NF()
    var
        Row: Record "R9 Order Row";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Clear(Row);
        Got := '';
        A := Page.RunModal(Page::"R9 W NF", Row);
        Expect('ok=no;a=LookupCancel;rec=//', Got + 'a=' + Format(A) + ';rec=' + Show(Row));
    end;

    [ModalPageHandler]
    procedure E_W_NF(var P: TestPage "R9 W NF")
    begin
        if TryOk_W_NF(P) then begin
            Got := 'ok=yes;';
            P.OK().Invoke();
        end else
            Got := 'ok=no;';
    end;

    [TryFunction]
    local procedure TryOk_W_NF(var P: TestPage "R9 W NF")
    var
        B: Boolean;
    begin
        B := P.OK().Enabled();
    end;

    [Test]
    [HandlerFunctions('L_W_NF')]
    procedure Left_W_NF()
    var
        Row: Record "R9 Order Row";
        A: Action;
    begin
        Seed(Row);
        A := Page.RunModal(Page::"R9 W NF", Row);
        Expect('a=LookupCancel;rec=//C', 'a=' + Format(A) + ';rec=' + Show(Row));
    end;

    [ModalPageHandler]
    procedure L_W_NF(var P: TestPage "R9 W NF")
    begin
        LeaveView();
        P.Cancel().Invoke();
    end;

    [Test]
    [HandlerFunctions('E_W_FN')]
    procedure Empty_W_FN()
    var
        Row: Record "R9 Order Row";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Clear(Row);
        Got := '';
        A := Page.RunModal(Page::"R9 W FN", Row);
        Expect('ok=no;a=LookupCancel;rec=//', Got + 'a=' + Format(A) + ';rec=' + Show(Row));
    end;

    [ModalPageHandler]
    procedure E_W_FN(var P: TestPage "R9 W FN")
    begin
        if TryOk_W_FN(P) then begin
            Got := 'ok=yes;';
            P.OK().Invoke();
        end else
            Got := 'ok=no;';
    end;

    [TryFunction]
    local procedure TryOk_W_FN(var P: TestPage "R9 W FN")
    var
        B: Boolean;
    begin
        B := P.OK().Enabled();
    end;

    [Test]
    [HandlerFunctions('L_W_FN')]
    procedure Left_W_FN()
    var
        Row: Record "R9 Order Row";
        A: Action;
    begin
        Seed(Row);
        A := Page.RunModal(Page::"R9 W FN", Row);
        Expect('a=LookupCancel;rec=//C', 'a=' + Format(A) + ';rec=' + Show(Row));
    end;

    [ModalPageHandler]
    procedure L_W_FN(var P: TestPage "R9 W FN")
    begin
        LeaveView();
        P.Cancel().Invoke();
    end;

    [Test]
    [HandlerFunctions('E_W_NI')]
    procedure Empty_W_NI()
    var
        Row: Record "R9 Order Row";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Clear(Row);
        Got := '';
        A := Page.RunModal(Page::"R9 W NI", Row);
        Expect('ok=no;a=LookupCancel;rec=//', Got + 'a=' + Format(A) + ';rec=' + Show(Row));
    end;

    [ModalPageHandler]
    procedure E_W_NI(var P: TestPage "R9 W NI")
    begin
        if TryOk_W_NI(P) then begin
            Got := 'ok=yes;';
            P.OK().Invoke();
        end else
            Got := 'ok=no;';
    end;

    [TryFunction]
    local procedure TryOk_W_NI(var P: TestPage "R9 W NI")
    var
        B: Boolean;
    begin
        B := P.OK().Enabled();
    end;

    [Test]
    [HandlerFunctions('L_W_NI')]
    procedure Left_W_NI()
    var
        Row: Record "R9 Order Row";
        A: Action;
    begin
        Seed(Row);
        A := Page.RunModal(Page::"R9 W NI", Row);
        Expect('a=LookupCancel;rec=//C', 'a=' + Format(A) + ';rec=' + Show(Row));
    end;

    [ModalPageHandler]
    procedure L_W_NI(var P: TestPage "R9 W NI")
    begin
        LeaveView();
        P.Cancel().Invoke();
    end;

    [Test]
    [HandlerFunctions('E_W_IN')]
    procedure Empty_W_IN()
    var
        Row: Record "R9 Order Row";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Clear(Row);
        Got := '';
        A := Page.RunModal(Page::"R9 W IN", Row);
        Expect('ok=no;a=LookupCancel;rec=//', Got + 'a=' + Format(A) + ';rec=' + Show(Row));
    end;

    [ModalPageHandler]
    procedure E_W_IN(var P: TestPage "R9 W IN")
    begin
        if TryOk_W_IN(P) then begin
            Got := 'ok=yes;';
            P.OK().Invoke();
        end else
            Got := 'ok=no;';
    end;

    [TryFunction]
    local procedure TryOk_W_IN(var P: TestPage "R9 W IN")
    var
        B: Boolean;
    begin
        B := P.OK().Enabled();
    end;

    [Test]
    [HandlerFunctions('L_W_IN')]
    procedure Left_W_IN()
    var
        Row: Record "R9 Order Row";
        A: Action;
    begin
        Seed(Row);
        A := Page.RunModal(Page::"R9 W IN", Row);
        Expect('a=LookupCancel;rec=//C', 'a=' + Format(A) + ';rec=' + Show(Row));
    end;

    [ModalPageHandler]
    procedure L_W_IN(var P: TestPage "R9 W IN")
    begin
        LeaveView();
        P.Cancel().Invoke();
    end;
}

page 63004 "R9 C NF"
{
    PageType = Card;
    SourceTable = "R9 Order Row";
    ApplicationArea = All;
    layout { area(Content) { repeater(Rows) { Editable = false; FreezeColumn = "Code"; field("Code"; Rec."Code") { ApplicationArea = All; } field(Grp; Rec.Grp) { ApplicationArea = All; } } } }
}

page 63005 "R9 C FN"
{
    PageType = Card;
    SourceTable = "R9 Order Row";
    ApplicationArea = All;
    layout { area(Content) { repeater(Rows) { FreezeColumn = "Code"; Editable = false; field("Code"; Rec."Code") { ApplicationArea = All; } field(Grp; Rec.Grp) { ApplicationArea = All; } } } }
}

page 63006 "R9 C NI"
{
    PageType = Card;
    SourceTable = "R9 Order Row";
    ApplicationArea = All;
    layout { area(Content) { repeater(Rows) { Editable = false; IndentationColumn = Rec.Num; ShowAsTree = true; field("Code"; Rec."Code") { ApplicationArea = All; } field(Grp; Rec.Grp) { ApplicationArea = All; } } } }
}

page 63007 "R9 C IN"
{
    PageType = Card;
    SourceTable = "R9 Order Row";
    ApplicationArea = All;
    layout { area(Content) { repeater(Rows) { IndentationColumn = Rec.Num; ShowAsTree = true; Editable = false; field("Code"; Rec."Code") { ApplicationArea = All; } field(Grp; Rec.Grp) { ApplicationArea = All; } } } }
}

codeunit 63001 "R9 C Order Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Got: Text;

    local procedure Seed(var Row: Record "R9 Order Row")
    begin
        Row.DeleteAll();
        Row.Init();
        Row."Code" := 'A';
        Row.Name := 'stored';
        Row.Grp := 'C';
        Row.Insert();
        Commit();
        Row.Get('A');
        Row.SetRange(Grp, 'C');
        Row.Name := 'caller';
    end;

    local procedure LeaveView()
    var
        Row: Record "R9 Order Row";
    begin
        Row.Get('A');
        Row.Grp := 'X';
        Row.Modify();
    end;

    local procedure Show(Row: Record "R9 Order Row"): Text
    begin
        exit(Row."Code" + '/' + Row.Name + '/' + Row.Grp);
    end;

    local procedure Expect(Want: Text; Have: Text)
    begin
        if Want <> Have then
            Error('OBS want %1 have %2', Want, Have);
    end;

    [Test]
    [HandlerFunctions('E_C_NF')]
    procedure Empty_C_NF()
    var
        Row: Record "R9 Order Row";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Clear(Row);
        Got := '';
        A := Page.RunModal(Page::"R9 C NF", Row);
        Expect('ok=no;a=LookupCancel;rec=//', Got + 'a=' + Format(A) + ';rec=' + Show(Row));
    end;

    [ModalPageHandler]
    procedure E_C_NF(var P: TestPage "R9 C NF")
    begin
        if TryOk_C_NF(P) then begin
            Got := 'ok=yes;';
            P.OK().Invoke();
        end else
            Got := 'ok=no;';
    end;

    [TryFunction]
    local procedure TryOk_C_NF(var P: TestPage "R9 C NF")
    var
        B: Boolean;
    begin
        B := P.OK().Enabled();
    end;

    [Test]
    [HandlerFunctions('L_C_NF')]
    procedure Left_C_NF()
    var
        Row: Record "R9 Order Row";
        A: Action;
    begin
        Seed(Row);
        A := Page.RunModal(Page::"R9 C NF", Row);
        Expect('a=LookupCancel;rec=A/stored/X', 'a=' + Format(A) + ';rec=' + Show(Row));
    end;

    [ModalPageHandler]
    procedure L_C_NF(var P: TestPage "R9 C NF")
    begin
        LeaveView();
        P.Cancel().Invoke();
    end;

    [Test]
    [HandlerFunctions('E_C_FN')]
    procedure Empty_C_FN()
    var
        Row: Record "R9 Order Row";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Clear(Row);
        Got := '';
        A := Page.RunModal(Page::"R9 C FN", Row);
        Expect('ok=no;a=LookupCancel;rec=//', Got + 'a=' + Format(A) + ';rec=' + Show(Row));
    end;

    [ModalPageHandler]
    procedure E_C_FN(var P: TestPage "R9 C FN")
    begin
        if TryOk_C_FN(P) then begin
            Got := 'ok=yes;';
            P.OK().Invoke();
        end else
            Got := 'ok=no;';
    end;

    [TryFunction]
    local procedure TryOk_C_FN(var P: TestPage "R9 C FN")
    var
        B: Boolean;
    begin
        B := P.OK().Enabled();
    end;

    [Test]
    [HandlerFunctions('L_C_FN')]
    procedure Left_C_FN()
    var
        Row: Record "R9 Order Row";
        A: Action;
    begin
        Seed(Row);
        A := Page.RunModal(Page::"R9 C FN", Row);
        Expect('a=LookupCancel;rec=A/stored/X', 'a=' + Format(A) + ';rec=' + Show(Row));
    end;

    [ModalPageHandler]
    procedure L_C_FN(var P: TestPage "R9 C FN")
    begin
        LeaveView();
        P.Cancel().Invoke();
    end;

    [Test]
    [HandlerFunctions('E_C_NI')]
    procedure Empty_C_NI()
    var
        Row: Record "R9 Order Row";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Clear(Row);
        Got := '';
        A := Page.RunModal(Page::"R9 C NI", Row);
        Expect('ok=no;a=LookupCancel;rec=//', Got + 'a=' + Format(A) + ';rec=' + Show(Row));
    end;

    [ModalPageHandler]
    procedure E_C_NI(var P: TestPage "R9 C NI")
    begin
        if TryOk_C_NI(P) then begin
            Got := 'ok=yes;';
            P.OK().Invoke();
        end else
            Got := 'ok=no;';
    end;

    [TryFunction]
    local procedure TryOk_C_NI(var P: TestPage "R9 C NI")
    var
        B: Boolean;
    begin
        B := P.OK().Enabled();
    end;

    [Test]
    [HandlerFunctions('L_C_NI')]
    procedure Left_C_NI()
    var
        Row: Record "R9 Order Row";
        A: Action;
    begin
        Seed(Row);
        A := Page.RunModal(Page::"R9 C NI", Row);
        Expect('a=LookupCancel;rec=A/stored/X', 'a=' + Format(A) + ';rec=' + Show(Row));
    end;

    [ModalPageHandler]
    procedure L_C_NI(var P: TestPage "R9 C NI")
    begin
        LeaveView();
        P.Cancel().Invoke();
    end;

    [Test]
    [HandlerFunctions('E_C_IN')]
    procedure Empty_C_IN()
    var
        Row: Record "R9 Order Row";
        A: Action;
    begin
        Row.DeleteAll();
        Commit();
        Clear(Row);
        Got := '';
        A := Page.RunModal(Page::"R9 C IN", Row);
        Expect('ok=no;a=LookupCancel;rec=//', Got + 'a=' + Format(A) + ';rec=' + Show(Row));
    end;

    [ModalPageHandler]
    procedure E_C_IN(var P: TestPage "R9 C IN")
    begin
        if TryOk_C_IN(P) then begin
            Got := 'ok=yes;';
            P.OK().Invoke();
        end else
            Got := 'ok=no;';
    end;

    [TryFunction]
    local procedure TryOk_C_IN(var P: TestPage "R9 C IN")
    var
        B: Boolean;
    begin
        B := P.OK().Enabled();
    end;

    [Test]
    [HandlerFunctions('L_C_IN')]
    procedure Left_C_IN()
    var
        Row: Record "R9 Order Row";
        A: Action;
    begin
        Seed(Row);
        A := Page.RunModal(Page::"R9 C IN", Row);
        Expect('a=LookupCancel;rec=A/stored/X', 'a=' + Format(A) + ';rec=' + Show(Row));
    end;

    [ModalPageHandler]
    procedure L_C_IN(var P: TestPage "R9 C IN")
    begin
        LeaveView();
        P.Cancel().Invoke();
    end;
}
