page 78480 "CRD Act List G"
{
    PageType = List;
    SourceTable = "CRD Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Nop)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                end;
            }
            action(GoC)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.Get('C');
                end;
            }
            action(Walk)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    if Rec.FindSet() then
                        repeat
                        until Rec.Next() = 0;
                end;
            }
        }
    }

    var
        Log: Codeunit "CRD Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('Q' + Rec."No.");
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('X' + Rec."No.");
    end;
}

page 78481 "CRD Act List B"
{
    PageType = List;
    SourceTable = "CRD Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Nop)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                end;
            }
            action(GoC)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.Get('C');
                end;
            }
            action(Walk)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    if Rec.FindSet() then
                        repeat
                        until Rec.Next() = 0;
                end;
            }
        }
    }

    var
        Log: Codeunit "CRD Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('Q' + Rec."No.");
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('X' + Rec."No.");
    end;
}

page 78482 "CRD Act Sheet G"
{
    PageType = Worksheet;
    SourceTable = "CRD Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Nop)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                end;
            }
            action(GoC)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.Get('C');
                end;
            }
            action(Walk)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    if Rec.FindSet() then
                        repeat
                        until Rec.Next() = 0;
                end;
            }
        }
    }

    var
        Log: Codeunit "CRD Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('Q' + Rec."No.");
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('X' + Rec."No.");
    end;
}

page 78483 "CRD Act Part G"
{
    PageType = ListPart;
    SourceTable = "CRD Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Nop)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                end;
            }
            action(GoC)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.Get('C');
                end;
            }
            action(Walk)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    if Rec.FindSet() then
                        repeat
                        until Rec.Next() = 0;
                end;
            }
        }
    }

    var
        Log: Codeunit "CRD Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;
}

page 78484 "CRD Act Host"
{
    PageType = Document;
    SourceTable = "CRD Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "CRD Act Part G")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    var
        Log: Codeunit "CRD Log";

    trigger OnClosePage()
    begin
        Log.Add('x' + Rec."No.");
    end;
}

codeunit 78472 "CRD Action Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Row: Record "CRD Row";
        Host: Record "CRD Host";
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "CRD Log";

    [Test]
    procedure ListG_GoC()
    var
        P: TestPage "CRD Act List G";
    begin
        Seed(3);
        P.OpenView();
        Log.Take();
        P.GoC.Invoke();
        Observer.Observe('at', P."No.".Value());
        Observer.Observe('calls', Log.Take());
        P.Close();
        Seen('at=C; calls=GA GC GC GB GA; close=GC QC XC; error=; code=');
    end;

    [Test]
    procedure ListG_Next_GoC()
    var
        P: TestPage "CRD Act List G";
    begin
        Seed(3);
        P.OpenView();
        Log.Take();
        P.Next();
        P.GoC.Invoke();
        Observer.Observe('at', P."No.".Value());
        Observer.Observe('calls', Log.Take());
        P.Close();
        Seen('at=C; calls=GB GB GC GC GB GA; close=GC QC XC; error=; code=');
    end;

    [Test]
    procedure ListG_Walk()
    var
        P: TestPage "CRD Act List G";
    begin
        Seed(3);
        P.OpenView();
        Log.Take();
        P.Walk.Invoke();
        Observer.Observe('at', P."No.".Value());
        Observer.Observe('calls', Log.Take());
        P.Close();
        Seen('at=C; calls=GA GC GC GB GA; close=GC QC XC; error=; code=');
    end;

    [Test]
    procedure ListG_Next_Walk()
    var
        P: TestPage "CRD Act List G";
    begin
        Seed(3);
        P.OpenView();
        Log.Take();
        P.Next();
        P.Walk.Invoke();
        Observer.Observe('at', P."No.".Value());
        Observer.Observe('calls', Log.Take());
        P.Close();
        Seen('at=C; calls=GB GB GC GC GB GA; close=GC QC XC; error=; code=');
    end;

    [Test]
    procedure ListG_Nop()
    var
        P: TestPage "CRD Act List G";
    begin
        Seed(3);
        P.OpenView();
        Log.Take();
        P.Nop.Invoke();
        Observer.Observe('at', P."No.".Value());
        Observer.Observe('calls', Log.Take());
        P.Close();
        Seen('at=A; calls=GA GA GA GB GC GA; close=QA XA; error=; code=');
    end;

    [Test]
    procedure ListG_Next_Nop()
    var
        P: TestPage "CRD Act List G";
    begin
        Seed(3);
        P.OpenView();
        Log.Take();
        P.Next();
        P.Nop.Invoke();
        Observer.Observe('at', P."No.".Value());
        Observer.Observe('calls', Log.Take());
        P.Close();
        Seen('at=B; calls=GB GB GB GB GC GB GA; close=GB QB XB; error=; code=');
    end;

    [Test]
    procedure ListG_GoC_Previous()
    var
        P: TestPage "CRD Act List G";
    begin
        Seed(3);
        P.OpenView();
        Log.Take();
        P.GoC.Invoke();
        P.Previous();
        Observer.Observe('at', P."No.".Value());
        Observer.Observe('calls', Log.Take());
        P.Close();
        Seen('at=B; calls=GA GC GC GB GA; close=GB QB XB; error=; code=');
    end;

    [Test]
    procedure ListB_GoC()
    var
        P: TestPage "CRD Act List B";
    begin
        Seed(3);
        P.OpenView();
        Log.Take();
        P.GoC.Invoke();
        Observer.Observe('at', P."No.".Value());
        Observer.Observe('calls', Log.Take());
        P.Close();
        Seen('at=C; calls=GA GC GC GB GA GC GC CC; close=QC XC; error=; code=');
    end;

    [Test]
    procedure ListB_Next_GoC()
    var
        P: TestPage "CRD Act List B";
    begin
        Seed(3);
        P.OpenView();
        Log.Take();
        P.Next();
        P.GoC.Invoke();
        Observer.Observe('at', P."No.".Value());
        Observer.Observe('calls', Log.Take());
        P.Close();
        Seen('at=C; calls=GB GB CB GB GC GC GB GA GC GC CC; close=QC XC; error=; code=');
    end;

    [Test]
    procedure ListB_Walk()
    var
        P: TestPage "CRD Act List B";
    begin
        Seed(3);
        P.OpenView();
        Log.Take();
        P.Walk.Invoke();
        Observer.Observe('at', P."No.".Value());
        Observer.Observe('calls', Log.Take());
        P.Close();
        Seen('at=C; calls=GA GC GC GB GA GC GC CC; close=QC XC; error=; code=');
    end;

    [Test]
    procedure ListB_Next_Walk()
    var
        P: TestPage "CRD Act List B";
    begin
        Seed(3);
        P.OpenView();
        Log.Take();
        P.Next();
        P.Walk.Invoke();
        Observer.Observe('at', P."No.".Value());
        Observer.Observe('calls', Log.Take());
        P.Close();
        Seen('at=C; calls=GB GB CB GB GC GC GB GA GC GC CC; close=QC XC; error=; code=');
    end;

    [Test]
    procedure ListB_Nop()
    var
        P: TestPage "CRD Act List B";
    begin
        Seed(3);
        P.OpenView();
        Log.Take();
        P.Nop.Invoke();
        Observer.Observe('at', P."No.".Value());
        Observer.Observe('calls', Log.Take());
        P.Close();
        Seen('at=A; calls=GA GA GA GB GC GA GA CA; close=QA XA; error=; code=');
    end;

    [Test]
    procedure ListB_Next_Nop()
    var
        P: TestPage "CRD Act List B";
    begin
        Seed(3);
        P.OpenView();
        Log.Take();
        P.Next();
        P.Nop.Invoke();
        Observer.Observe('at', P."No.".Value());
        Observer.Observe('calls', Log.Take());
        P.Close();
        Seen('at=B; calls=GB GB CB GB GB GB GC GB GA GB GB CB; close=QB XB; error=; code=');
    end;

    [Test]
    procedure ListB_GoC_Previous()
    var
        P: TestPage "CRD Act List B";
    begin
        Seed(3);
        P.OpenView();
        Log.Take();
        P.GoC.Invoke();
        P.Previous();
        Observer.Observe('at', P."No.".Value());
        Observer.Observe('calls', Log.Take());
        P.Close();
        Seen('at=B; calls=GA GC GC GB GA GC GC CC GB GB CB; close=QB XB; error=; code=');
    end;

    [Test]
    procedure SheetG_GoC()
    var
        P: TestPage "CRD Act Sheet G";
    begin
        Seed(3);
        P.OpenView();
        Log.Take();
        P.GoC.Invoke();
        Observer.Observe('at', P."No.".Value());
        Observer.Observe('calls', Log.Take());
        P.Close();
        Seen('at=C; calls=GA GC GC GB GA; close=GC QC XC; error=; code=');
    end;

    [Test]
    procedure SheetG_Next_GoC()
    var
        P: TestPage "CRD Act Sheet G";
    begin
        Seed(3);
        P.OpenView();
        Log.Take();
        P.Next();
        P.GoC.Invoke();
        Observer.Observe('at', P."No.".Value());
        Observer.Observe('calls', Log.Take());
        P.Close();
        Seen('at=C; calls=GB GB GC GC GB GA; close=GC QC XC; error=; code=');
    end;

    [Test]
    procedure SheetG_Walk()
    var
        P: TestPage "CRD Act Sheet G";
    begin
        Seed(3);
        P.OpenView();
        Log.Take();
        P.Walk.Invoke();
        Observer.Observe('at', P."No.".Value());
        Observer.Observe('calls', Log.Take());
        P.Close();
        Seen('at=C; calls=GA GC GC GB GA; close=GC QC XC; error=; code=');
    end;

    [Test]
    procedure SheetG_Next_Walk()
    var
        P: TestPage "CRD Act Sheet G";
    begin
        Seed(3);
        P.OpenView();
        Log.Take();
        P.Next();
        P.Walk.Invoke();
        Observer.Observe('at', P."No.".Value());
        Observer.Observe('calls', Log.Take());
        P.Close();
        Seen('at=C; calls=GB GB GC GC GB GA; close=GC QC XC; error=; code=');
    end;

    [Test]
    procedure SheetG_Nop()
    var
        P: TestPage "CRD Act Sheet G";
    begin
        Seed(3);
        P.OpenView();
        Log.Take();
        P.Nop.Invoke();
        Observer.Observe('at', P."No.".Value());
        Observer.Observe('calls', Log.Take());
        P.Close();
        Seen('at=A; calls=GA GA GA GB GC GA; close=QA XA; error=; code=');
    end;

    [Test]
    procedure SheetG_Next_Nop()
    var
        P: TestPage "CRD Act Sheet G";
    begin
        Seed(3);
        P.OpenView();
        Log.Take();
        P.Next();
        P.Nop.Invoke();
        Observer.Observe('at', P."No.".Value());
        Observer.Observe('calls', Log.Take());
        P.Close();
        Seen('at=B; calls=GB GB GB GB GC GB GA; close=GB QB XB; error=; code=');
    end;

    [Test]
    procedure SheetG_GoC_Previous()
    var
        P: TestPage "CRD Act Sheet G";
    begin
        Seed(3);
        P.OpenView();
        Log.Take();
        P.GoC.Invoke();
        P.Previous();
        Observer.Observe('at', P."No.".Value());
        Observer.Observe('calls', Log.Take());
        P.Close();
        Seen('at=B; calls=GA GC GC GB GA; close=GB QB XB; error=; code=');
    end;

    [Test]
    procedure PartG_GoC()
    var
        P: TestPage "CRD Act Host";
    begin
        Seed(3);
        P.OpenView();
        Log.Take();
        P.Lines.GoC.Invoke();
        Observer.Observe('at', P.Lines."No.".Value());
        Observer.Observe('calls', Log.Take());
        P.Close();
        Seen('at=C; calls=GA GC GC GB GA; close=GC xH1; error=; code=');
    end;

    [Test]
    procedure PartG_Next_GoC()
    var
        P: TestPage "CRD Act Host";
    begin
        Seed(3);
        P.OpenView();
        Log.Take();
        P.Lines.Next();
        P.Lines.GoC.Invoke();
        Observer.Observe('at', P.Lines."No.".Value());
        Observer.Observe('calls', Log.Take());
        P.Close();
        Seen('at=C; calls=GB GB GC GC GB GA; close=GC xH1; error=; code=');
    end;

    [Test]
    procedure PartG_Walk()
    var
        P: TestPage "CRD Act Host";
    begin
        Seed(3);
        P.OpenView();
        Log.Take();
        P.Lines.Walk.Invoke();
        Observer.Observe('at', P.Lines."No.".Value());
        Observer.Observe('calls', Log.Take());
        P.Close();
        Seen('at=C; calls=GA GC GC GB GA; close=GC xH1; error=; code=');
    end;

    [Test]
    procedure PartG_Next_Walk()
    var
        P: TestPage "CRD Act Host";
    begin
        Seed(3);
        P.OpenView();
        Log.Take();
        P.Lines.Next();
        P.Lines.Walk.Invoke();
        Observer.Observe('at', P.Lines."No.".Value());
        Observer.Observe('calls', Log.Take());
        P.Close();
        Seen('at=C; calls=GB GB GC GC GB GA; close=GC xH1; error=; code=');
    end;

    [Test]
    procedure PartG_Nop()
    var
        P: TestPage "CRD Act Host";
    begin
        Seed(3);
        P.OpenView();
        Log.Take();
        P.Lines.Nop.Invoke();
        Observer.Observe('at', P.Lines."No.".Value());
        Observer.Observe('calls', Log.Take());
        P.Close();
        Seen('at=A; calls=GA GA GA GB GC GA; close=xH1; error=; code=');
    end;

    [Test]
    procedure PartG_Next_Nop()
    var
        P: TestPage "CRD Act Host";
    begin
        Seed(3);
        P.OpenView();
        Log.Take();
        P.Lines.Next();
        P.Lines.Nop.Invoke();
        Observer.Observe('at', P.Lines."No.".Value());
        Observer.Observe('calls', Log.Take());
        P.Close();
        Seen('at=B; calls=GB GB GB GB GC GB GA; close=GB xH1; error=; code=');
    end;

    [Test]
    procedure PartG_GoC_Previous()
    var
        P: TestPage "CRD Act Host";
    begin
        Seed(3);
        P.OpenView();
        Log.Take();
        P.Lines.GoC.Invoke();
        P.Lines.Previous();
        Observer.Observe('at', P.Lines."No.".Value());
        Observer.Observe('calls', Log.Take());
        P.Close();
        Seen('at=B; calls=GA GC GC GB GA; close=GB xH1; error=; code=');
    end;

    local procedure Seen(Want: Text)
    begin
        Observer.Observe('close', Log.Take());
        Observer.Observe('error', GetLastErrorText());
        Observer.Observe('code', GetLastErrorCode());
        Observer.Check(Want);
    end;

    local procedure Seed(Rows: Integer)
    var
        i: Integer;
    begin
        Observer.Discard();
        ClearLastError();
        Row.DeleteAll();
        Host.DeleteAll();
        for i := 1 to Rows do begin
            Row.Init();
            Row."No." := CopyStr('ABC', i, 1);
            Row."Host No." := 'H1';
            Row.Insert();
        end;
        Host.Init();
        Host."No." := 'H1';
        Host.Insert();
        Commit();
        Log.Take();
    end;
}
