// The cells of corpus tests/al-language-onprem/language/methods/ByValueCallFactsScope.al, as a neighbor app.
table 57230 "BVFS Entry"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; "Item Code"; Code[20]) { }
        field(3; "Company Name"; Text[30]) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
        key(ByItem; "Item Code") { }
    }

    // Shape 1: a filter. Shape 2: a declared secondary key, no filter. Both stand on entry 1.
    procedure Prepare(var E: Record "BVFS Entry"; Shape: Integer)
    begin
        if Shape = 1 then
            E.SetRange("Item Code", 'A')
        else
            E.SetCurrentKey("Item Code");
        E.Get(1);
    end;

    procedure Facts(var E: Record "BVFS Entry"): Text
    begin
        exit('id=' + Format(E."Entry No.") + ' f={' + E.GetFilters() + '} n=' + Format(E.Count()) + ' key=' + E.CurrentKey()
            + ' asc=' + Format(E.Ascending()) + ' grp=' + Format(E.FilterGroup()));
    end;

    [Scope('OnPrem')]
    local procedure CalleeScope(E: Record "BVFS Entry"): Text
    begin
        exit(Facts(E));
    end;

    procedure ToCalleeScope(Shape: Integer): Text
    var
        E: Record "BVFS Entry";
    begin
        Prepare(E, Shape);
        exit(CalleeScope(E));
    end;

    [Scope('OnPrem')]
    procedure CallerScope(Shape: Integer): Text
    var
        E: Record "BVFS Entry";
    begin
        Prepare(E, Shape);
        exit(Plain(E));
    end;

    local procedure Plain(E: Record "BVFS Entry"): Text
    begin
        exit(Facts(E));
    end;

    [Scope('OnPrem')]
    procedure RowScope(E: Record "BVFS Entry"): Text
    begin
        exit(Facts(E));
    end;

    procedure RowPlain(E: Record "BVFS Entry"): Text
    begin
        exit(Facts(E));
    end;
}

tableextension 57231 "BVFS Entry Ext" extends "BVFS Entry"
{
    [Scope('OnPrem')]
    local procedure CalleeScopeX(E: Record "BVFS Entry"): Text
    begin
        exit(Facts(E));
    end;

    procedure ToCalleeScopeX(Shape: Integer): Text
    var
        E: Record "BVFS Entry";
    begin
        Prepare(E, Shape);
        exit(CalleeScopeX(E));
    end;

    [Scope('OnPrem')]
    procedure CallerScopeX(Shape: Integer): Text
    var
        E: Record "BVFS Entry";
    begin
        Prepare(E, Shape);
        exit(PlainX(E));
    end;

    local procedure PlainX(E: Record "BVFS Entry"): Text
    begin
        exit(Facts(E));
    end;
}

table 57232 "BVFS Buffer"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Line No."; Integer) { }
    }

    keys
    {
        key(PK; "Line No.") { Clustered = true; }
    }

    [Scope('OnPrem')]
    procedure OfScope(E: Record "BVFS Entry"): Text
    begin
        exit(E.Facts(E));
    end;

    procedure OfPlain(E: Record "BVFS Entry"): Text
    begin
        exit(E.Facts(E));
    end;
}

table 57233 "BVFS Third"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Line No."; Integer) { }
    }

    keys
    {
        key(PK; "Line No.") { Clustered = true; }
    }

    [Scope('OnPrem')]
    procedure FromScope(Shape: Integer): Text
    var
        E: Record "BVFS Entry";
        Buffer: Record "BVFS Buffer";
    begin
        E.Prepare(E, Shape);
        exit(Buffer.OfPlain(E));
    end;
}

codeunit 57234 "BVFS Caller"
{
    [Scope('OnPrem')]
    procedure FromScope(Shape: Integer): Text
    var
        E: Record "BVFS Entry";
        Buffer: Record "BVFS Buffer";
    begin
        E.Prepare(E, Shape);
        exit(Buffer.OfPlain(E));
    end;
}

// What the triggers read, and the shape and mode they take.
codeunit 57235 "BVFS Log"
{
    SingleInstance = true;

    var
        Log: Text;
        Shape: Integer;
        Mode: Text;

    procedure Arm(NewShape: Integer; NewMode: Text)
    begin
        Log := '';
        Shape := NewShape;
        Mode := NewMode;
    end;

    procedure GetShape(): Integer
    begin
        exit(Shape);
    end;

    procedure GetMode(): Text
    begin
        exit(Mode);
    end;

    procedure Add(Value: Text)
    begin
        Log := Value;
    end;

    procedure Take(): Text
    var
        Result: Text;
    begin
        Result := Log;
        Log := '';
        exit(Result);
    end;
}

page 57236 "BVFS List"
{
    PageType = List;
    SourceTable = "BVFS Entry";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Entry No."; Rec."Entry No.") { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "BVFS Log";

    trigger OnAfterGetRecord()
    begin
        if Rec."Entry No." <> 1 then
            exit;
        case Log.GetMode() of
            'Scope':
                Log.Add(OwnScope(Rec));
        end;
    end;

    [Scope('OnPrem')]
    local procedure OwnScope(E: Record "BVFS Entry"): Text
    begin
        exit(E.Facts(E));
    end;
}

page 57237 "BVFS Worksheet"
{
    PageType = Worksheet;
    SourceTable = "BVFS Entry";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Entry No."; Rec."Entry No.") { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "BVFS Log";

    trigger OnOpenPage()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange("Entry No.", 1);
        Rec.FilterGroup(0);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        case Log.GetMode() of
            'Scope':
                Log.Add(Rec.RowScope(Rec));
            'ViaScope':
                ViaScope();
        end;
    end;

    [Scope('OnPrem')]
    local procedure ViaScope()
    begin
        Log.Add(Rec.RowPlain(Rec));
    end;
}

codeunit 57244 "BVFS By Value Call Facts"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "BVFS Log";

    local procedure Initialize()
    var
        E: Record "BVFS Entry";
        Third: Record "BVFS Third";
        i: Integer;
    begin
        E.DeleteAll();
        Third.DeleteAll();
        for i := 1 to 4 do begin
            E."Entry No." := i;
            E."Item Code" := CopyStr('AABB', i, 1);
            E."Company Name" := CopyStr(CompanyName(), 1, MaxStrLen(E."Company Name"));
            E.Insert();
        end;
        Log.Arm(1, '');
    end;

    [Test]
    procedure ByValueScope_OtherTable_CalleeScope()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFS Entry";
        Buffer: Record "BVFS Buffer";
    begin
        Initialize();
        E.Prepare(E, 1);
        Observer.Observe('filter', Buffer.OfScope(E));
        Clear(E);
        E.Prepare(E, 2);
        Observer.Observe('second key', Buffer.OfScope(E));
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueScope_OtherTable_CodeunitCallerScope()
    var
        Observer: Codeunit "BP Observer";
        Caller: Codeunit "BVFS Caller";
    begin
        Initialize();
        Observer.Observe('filter', Caller.FromScope(1));
        Observer.Observe('second key', Caller.FromScope(2));
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueScope_OtherTable_ThirdTableCallerScope()
    var
        Observer: Codeunit "BP Observer";
        Third: Record "BVFS Third";
    begin
        Initialize();
        Observer.Observe('filter', Third.FromScope(1));
        Observer.Observe('second key', Third.FromScope(2));
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueScope_Table_CalleeScope()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFS Entry";
    begin
        Initialize();
        Observer.Observe('filter', E.ToCalleeScope(1));
        Observer.Observe('second key', E.ToCalleeScope(2));
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueScope_Table_CallerScope()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFS Entry";
    begin
        Initialize();
        Observer.Observe('filter', E.CallerScope(1));
        Observer.Observe('second key', E.CallerScope(2));
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueScope_TableExt_CalleeScope()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFS Entry";
    begin
        Initialize();
        Observer.Observe('filter', E.ToCalleeScopeX(1));
        Observer.Observe('second key', E.ToCalleeScopeX(2));
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueScope_TableExt_CallerScope()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFS Entry";
    begin
        Initialize();
        Observer.Observe('filter', E.CallerScopeX(1));
        Observer.Observe('second key', E.CallerScopeX(2));
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueScope_List_OwnProcedureScope()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFS Entry";
        List: TestPage "BVFS List";
    begin
        Initialize();
        E.SetCurrentKey("Item Code");
        E.SetRange("Entry No.", 1, 2);
        Log.Arm(1, 'Scope');
        List.Trap();
        Page.Run(Page::"BVFS List", E);
        Observer.Observe('filter', Log.Take());
        List.Close();
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueScope_Worksheet_RowProcedureScope()
    var
        Observer: Codeunit "BP Observer";
        Worksheet: TestPage "BVFS Worksheet";
    begin
        Initialize();
        Log.Arm(1, 'Scope');
        Worksheet.OpenEdit();
        Observer.Observe('group 2 filter', Log.Take());
        Worksheet.Close();
        Observer.Expect('group 2 filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueScope_Worksheet_ViaProcedureScope()
    var
        Observer: Codeunit "BP Observer";
        Worksheet: TestPage "BVFS Worksheet";
    begin
        Initialize();
        Log.Arm(1, 'ViaScope');
        Worksheet.OpenEdit();
        Observer.Observe('group 2 filter', Log.Take());
        Worksheet.Close();
        Observer.Expect('group 2 filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;
}
