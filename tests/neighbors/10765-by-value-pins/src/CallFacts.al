// The cells of corpus tests/al-language/language/methods/general/ByValueCallFacts.al, as a neighbor app, without
// ByValueFacts_Worksheet_RowProcedureTryFunction, which main and this branch refuse.
table 57200 "BVFC Entry"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; "Item Code"; Code[20]) { }
        field(3; "Company Name"; Text[30]) { }
        field(4; "Item Entries"; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("BVFC Entry" where("Item Code" = field("Item Code")));
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
        key(ByItem; "Item Code") { }
    }

    // Shape 1: a filter. Shape 2: a declared secondary key, no filter. Both stand on entry 1.
    procedure Prepare(var E: Record "BVFC Entry"; Shape: Integer)
    begin
        if Shape = 1 then
            E.SetRange("Item Code", 'A')
        else
            E.SetCurrentKey("Item Code");
        E.Get(1);
    end;

    procedure Facts(var E: Record "BVFC Entry"): Text
    begin
        exit('id=' + Format(E."Entry No.") + ' f={' + E.GetFilters() + '} n=' + Format(E.Count()) + ' key=' + E.CurrentKey()
            + ' asc=' + Format(E.Ascending()) + ' grp=' + Format(E.FilterGroup()));
    end;

    [NonDebuggable]
    local procedure CalleeNonDebuggable(E: Record "BVFC Entry"): Text
    begin
        exit(Facts(E));
    end;

    procedure ToCalleeNonDebuggable(Shape: Integer): Text
    var
        E: Record "BVFC Entry";
    begin
        Prepare(E, Shape);
        exit(CalleeNonDebuggable(E));
    end;

    [NonDebuggable]
    procedure CallerNonDebuggable(Shape: Integer): Text
    var
        E: Record "BVFC Entry";
    begin
        Prepare(E, Shape);
        exit(Plain(E));
    end;

    [InherentPermissions(PermissionObjectType::TableData, Database::"BVFC Entry", 'r')]
    local procedure CalleeInherentPermissions(E: Record "BVFC Entry"): Text
    begin
        exit(Facts(E));
    end;

    procedure ToCalleeInherentPermissions(Shape: Integer): Text
    var
        E: Record "BVFC Entry";
    begin
        Prepare(E, Shape);
        exit(CalleeInherentPermissions(E));
    end;

    [InherentPermissions(PermissionObjectType::TableData, Database::"BVFC Entry", 'r')]
    procedure CallerInherentPermissions(Shape: Integer): Text
    var
        E: Record "BVFC Entry";
    begin
        Prepare(E, Shape);
        exit(Plain(E));
    end;

    [CommitBehavior(CommitBehavior::Ignore)]
    local procedure CalleeCommitBehavior(E: Record "BVFC Entry"): Text
    begin
        exit(Facts(E));
    end;

    procedure ToCalleeCommitBehavior(Shape: Integer): Text
    var
        E: Record "BVFC Entry";
    begin
        Prepare(E, Shape);
        exit(CalleeCommitBehavior(E));
    end;

    [CommitBehavior(CommitBehavior::Ignore)]
    procedure CallerCommitBehavior(Shape: Integer): Text
    var
        E: Record "BVFC Entry";
    begin
        Prepare(E, Shape);
        exit(Plain(E));
    end;

    [ErrorBehavior(ErrorBehavior::Collect)]
    local procedure CalleeErrorBehavior(E: Record "BVFC Entry"): Text
    begin
        exit(Facts(E));
    end;

    procedure ToCalleeErrorBehavior(Shape: Integer): Text
    var
        E: Record "BVFC Entry";
    begin
        Prepare(E, Shape);
        exit(CalleeErrorBehavior(E));
    end;

    [ErrorBehavior(ErrorBehavior::Collect)]
    procedure CallerErrorBehavior(Shape: Integer): Text
    var
        E: Record "BVFC Entry";
    begin
        Prepare(E, Shape);
        exit(Plain(E));
    end;

    local procedure Plain(E: Record "BVFC Entry"): Text
    begin
        exit(Facts(E));
    end;

    local procedure First(E: Record "BVFC Entry"; Tag: Text; Amount: Decimal): Text
    begin
        exit(Tag + ' ' + Format(Amount) + ' ' + Facts(E));
    end;

    procedure ToFirst(Shape: Integer): Text
    var
        E: Record "BVFC Entry";
    begin
        Prepare(E, Shape);
        exit(First(E, 'tag', 2));
    end;

    [NonDebuggable]
    procedure RowNonDebuggable(E: Record "BVFC Entry"): Text
    begin
        exit(Facts(E));
    end;

    [InherentPermissions(PermissionObjectType::TableData, Database::"BVFC Entry", 'r')]
    procedure RowInherentPermissions(E: Record "BVFC Entry"): Text
    begin
        exit(Facts(E));
    end;

    [CommitBehavior(CommitBehavior::Ignore)]
    procedure RowCommitBehavior(E: Record "BVFC Entry"): Text
    begin
        exit(Facts(E));
    end;

    [ErrorBehavior(ErrorBehavior::Collect)]
    procedure RowErrorBehavior(E: Record "BVFC Entry"): Text
    begin
        exit(Facts(E));
    end;

    [Obsolete('The attribute is under test.', '1.0')]
    procedure RowObsolete(E: Record "BVFC Entry"): Text
    begin
        exit(Facts(E));
    end;

    // The declared secondary key, no filter, a ReadIsolation level ('' is the default one) and one more state.
    procedure PrepareState(var E: Record "BVFC Entry"; Level: Text; State: Text)
    begin
        E.SetLevel(E, Level);
        E.SetCurrentKey("Item Code");
        case State of
            'LoadBeforeRead', 'LoadWithoutRead':
                E.SetLoadFields("Item Code");
            'AutoCalc':
                E.SetAutoCalcFields("Item Entries");
        end;
        if State <> 'LoadWithoutRead' then
            E.Get(1);
        case State of
            'LoadAfterRead':
                E.SetLoadFields("Item Code");
            'Descending':
                E.Ascending(false);
        end;
    end;

    procedure SetLevel(var E: Record "BVFC Entry"; Level: Text)
    begin
        case Level of
            'ReadUncommitted':
                E.ReadIsolation := IsolationLevel::ReadUncommitted;
            'ReadCommitted':
                E.ReadIsolation := IsolationLevel::ReadCommitted;
            'RepeatableRead':
                E.ReadIsolation := IsolationLevel::RepeatableRead;
            'UpdLock':
                E.ReadIsolation := IsolationLevel::UpdLock;
        end;
    end;

    [TryFunction]
    procedure RowTryFunction(E: Record "BVFC Entry"; var Result: Text)
    begin
        Result := Facts(E);
    end;

    procedure RowPlain(E: Record "BVFC Entry"): Text
    begin
        exit(Facts(E));
    end;
}

tableextension 57201 "BVFC Entry Ext" extends "BVFC Entry"
{
    [NonDebuggable]
    local procedure CalleeNonDebuggableX(E: Record "BVFC Entry"): Text
    begin
        exit(Facts(E));
    end;

    procedure ToCalleeNonDebuggableX(Shape: Integer): Text
    var
        E: Record "BVFC Entry";
    begin
        Prepare(E, Shape);
        exit(CalleeNonDebuggableX(E));
    end;

    [NonDebuggable]
    procedure CallerNonDebuggableX(Shape: Integer): Text
    var
        E: Record "BVFC Entry";
    begin
        Prepare(E, Shape);
        exit(PlainX(E));
    end;

    [InherentPermissions(PermissionObjectType::TableData, Database::"BVFC Entry", 'r')]
    local procedure CalleeInherentPermissionsX(E: Record "BVFC Entry"): Text
    begin
        exit(Facts(E));
    end;

    procedure ToCalleeInherentPermissionsX(Shape: Integer): Text
    var
        E: Record "BVFC Entry";
    begin
        Prepare(E, Shape);
        exit(CalleeInherentPermissionsX(E));
    end;

    [InherentPermissions(PermissionObjectType::TableData, Database::"BVFC Entry", 'r')]
    procedure CallerInherentPermissionsX(Shape: Integer): Text
    var
        E: Record "BVFC Entry";
    begin
        Prepare(E, Shape);
        exit(PlainX(E));
    end;

    [CommitBehavior(CommitBehavior::Ignore)]
    local procedure CalleeCommitBehaviorX(E: Record "BVFC Entry"): Text
    begin
        exit(Facts(E));
    end;

    procedure ToCalleeCommitBehaviorX(Shape: Integer): Text
    var
        E: Record "BVFC Entry";
    begin
        Prepare(E, Shape);
        exit(CalleeCommitBehaviorX(E));
    end;

    [CommitBehavior(CommitBehavior::Ignore)]
    procedure CallerCommitBehaviorX(Shape: Integer): Text
    var
        E: Record "BVFC Entry";
    begin
        Prepare(E, Shape);
        exit(PlainX(E));
    end;

    [ErrorBehavior(ErrorBehavior::Collect)]
    local procedure CalleeErrorBehaviorX(E: Record "BVFC Entry"): Text
    begin
        exit(Facts(E));
    end;

    procedure ToCalleeErrorBehaviorX(Shape: Integer): Text
    var
        E: Record "BVFC Entry";
    begin
        Prepare(E, Shape);
        exit(CalleeErrorBehaviorX(E));
    end;

    [ErrorBehavior(ErrorBehavior::Collect)]
    procedure CallerErrorBehaviorX(Shape: Integer): Text
    var
        E: Record "BVFC Entry";
    begin
        Prepare(E, Shape);
        exit(PlainX(E));
    end;

    local procedure PlainX(E: Record "BVFC Entry"): Text
    begin
        exit(Facts(E));
    end;

    local procedure FirstX(E: Record "BVFC Entry"; Tag: Text; Amount: Decimal): Text
    begin
        exit(Tag + ' ' + Format(Amount) + ' ' + Facts(E));
    end;

    procedure ToFirstX(Shape: Integer): Text
    var
        E: Record "BVFC Entry";
    begin
        Prepare(E, Shape);
        exit(FirstX(E, 'tag', 2));
    end;
}

table 57202 "BVFC Buffer"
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

    [NonDebuggable]
    procedure OfNonDebuggable(E: Record "BVFC Entry"): Text
    begin
        exit(E.Facts(E));
    end;

    [InherentPermissions(PermissionObjectType::TableData, Database::"BVFC Entry", 'r')]
    procedure OfInherentPermissions(E: Record "BVFC Entry"): Text
    begin
        exit(E.Facts(E));
    end;

    [CommitBehavior(CommitBehavior::Ignore)]
    procedure OfCommitBehavior(E: Record "BVFC Entry"): Text
    begin
        exit(E.Facts(E));
    end;

    [ErrorBehavior(ErrorBehavior::Collect)]
    procedure OfErrorBehavior(E: Record "BVFC Entry"): Text
    begin
        exit(E.Facts(E));
    end;

    procedure OfPlain(E: Record "BVFC Entry"): Text
    begin
        exit(E.Facts(E));
    end;

    // The view, whether a field outside the caller's SetLoadFields is loaded before and after a read of the copy, and the FlowField
    // after it (0 when BC hands no SetAutoCalcFields).
    procedure OfState(E: Record "BVFC Entry") Result: Text
    begin
        Result := 'loaded=' + Format(E.AreFieldsLoaded("Company Name")) + ' ' + E.Facts(E);
        E.FindLast();
        Result += ' loaded=' + Format(E.AreFieldsLoaded("Company Name")) + ' calc=' + Format(E."Item Entries");
    end;

    procedure OfFirstOfTwo(E: Record "BVFC Entry"; Qty: Integer): Text
    begin
        exit(Format(Qty) + ' ' + E.Facts(E));
    end;

    procedure OfFirstOfThree(E: Record "BVFC Entry"; var Result: Text; Tag: Code[10])
    begin
        Result := Tag + ' ' + E.Facts(E);
    end;

    procedure OfCompany(C: Record Company): Text
    begin
        exit('named=' + Format(C.Name <> '') + ' f={' + C.GetFilters() + '} key=' + C.CurrentKey()
            + ' asc=' + Format(C.Ascending()) + ' grp=' + Format(C.FilterGroup()));
    end;

    procedure OfField(F: Record Field): Text
    begin
        exit('no=' + Format(F."No.") + ' f={' + F.GetFilters() + '} key=' + F.CurrentKey() + ' asc=' + Format(F.Ascending())
            + ' grp=' + Format(F.FilterGroup()));
    end;

}

table 57203 "BVFC Third"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; Mode; Integer)
        {
            trigger OnValidate()
            var
                E: Record "BVFC Entry";
                Buffer: Record "BVFC Buffer";
                Log: Codeunit "BVFC Log";
            begin
                E.Prepare(E, Log.GetShape());
                Log.Add(Buffer.OfPlain(E));
            end;
        }
    }

    keys
    {
        key(PK; "Line No.") { Clustered = true; }
    }

    trigger OnModify()
    var
        E: Record "BVFC Entry";
        Buffer: Record "BVFC Buffer";
        Log: Codeunit "BVFC Log";
    begin
        E.Prepare(E, Log.GetShape());
        Log.Add(Buffer.OfPlain(E));
    end;

    trigger OnDelete()
    var
        E: Record "BVFC Entry";
        Buffer: Record "BVFC Buffer";
        Log: Codeunit "BVFC Log";
    begin
        E.Prepare(E, Log.GetShape());
        Log.Add(Buffer.OfPlain(E));
    end;

    trigger OnRename()
    var
        E: Record "BVFC Entry";
        Buffer: Record "BVFC Buffer";
        Log: Codeunit "BVFC Log";
    begin
        E.Prepare(E, Log.GetShape());
        Log.Add(Buffer.OfPlain(E));
    end;

    [NonDebuggable]
    procedure FromNonDebuggable(Shape: Integer): Text
    var
        E: Record "BVFC Entry";
        Buffer: Record "BVFC Buffer";
    begin
        E.Prepare(E, Shape);
        exit(Buffer.OfPlain(E));
    end;

    [InherentPermissions(PermissionObjectType::TableData, Database::"BVFC Entry", 'r')]
    procedure FromInherentPermissions(Shape: Integer): Text
    var
        E: Record "BVFC Entry";
        Buffer: Record "BVFC Buffer";
    begin
        E.Prepare(E, Shape);
        exit(Buffer.OfPlain(E));
    end;

    [CommitBehavior(CommitBehavior::Ignore)]
    procedure FromCommitBehavior(Shape: Integer): Text
    var
        E: Record "BVFC Entry";
        Buffer: Record "BVFC Buffer";
    begin
        E.Prepare(E, Shape);
        exit(Buffer.OfPlain(E));
    end;

    [ErrorBehavior(ErrorBehavior::Collect)]
    procedure FromErrorBehavior(Shape: Integer): Text
    var
        E: Record "BVFC Entry";
        Buffer: Record "BVFC Buffer";
    begin
        E.Prepare(E, Shape);
        exit(Buffer.OfPlain(E));
    end;

    procedure FromState(Level: Text; State: Text): Text
    var
        E: Record "BVFC Entry";
        Buffer: Record "BVFC Buffer";
    begin
        E.PrepareState(E, Level, State);
        exit(Buffer.OfState(E));
    end;

    procedure FromIsolated(): Text
    var
        E: Record "BVFC Entry";
        Buffer: Record "BVFC Buffer";
    begin
        E.ReadIsolation := IsolationLevel::UpdLock;
        E.Prepare(E, 2);
        exit(Buffer.OfPlain(E));
    end;

    [TryFunction]
    procedure FromTryFunction(Shape: Integer; var Result: Text)
    var
        E: Record "BVFC Entry";
        Buffer: Record "BVFC Buffer";
    begin
        E.Prepare(E, Shape);
        Result := Buffer.OfPlain(E);
    end;
}

codeunit 57204 "BVFC Caller"
{
    [NonDebuggable]
    procedure FromNonDebuggable(Shape: Integer): Text
    var
        E: Record "BVFC Entry";
        Buffer: Record "BVFC Buffer";
    begin
        E.Prepare(E, Shape);
        exit(Buffer.OfPlain(E));
    end;

    [InherentPermissions(PermissionObjectType::TableData, Database::"BVFC Entry", 'r')]
    procedure FromInherentPermissions(Shape: Integer): Text
    var
        E: Record "BVFC Entry";
        Buffer: Record "BVFC Buffer";
    begin
        E.Prepare(E, Shape);
        exit(Buffer.OfPlain(E));
    end;

    [CommitBehavior(CommitBehavior::Ignore)]
    procedure FromCommitBehavior(Shape: Integer): Text
    var
        E: Record "BVFC Entry";
        Buffer: Record "BVFC Buffer";
    begin
        E.Prepare(E, Shape);
        exit(Buffer.OfPlain(E));
    end;

    [ErrorBehavior(ErrorBehavior::Collect)]
    procedure FromErrorBehavior(Shape: Integer): Text
    var
        E: Record "BVFC Entry";
        Buffer: Record "BVFC Buffer";
    begin
        E.Prepare(E, Shape);
        exit(Buffer.OfPlain(E));
    end;

    [Obsolete('The attribute is under test.', '1.0')]
    procedure FromObsolete(Shape: Integer): Text
    var
        E: Record "BVFC Entry";
        Buffer: Record "BVFC Buffer";
    begin
        E.Prepare(E, Shape);
        exit(Buffer.OfPlain(E));
    end;
}

// What the triggers read, and the shape and mode they take.
codeunit 57205 "BVFC Log"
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

page 57206 "BVFC List"
{
    PageType = List;
    SourceTable = "BVFC Entry";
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
        Log: Codeunit "BVFC Log";

    trigger OnAfterGetRecord()
    begin
        if Rec."Entry No." <> 1 then
            exit;
        case Log.GetMode() of
            'NonDebuggable':
                Log.Add(OwnNonDebuggable(Rec));
            'InherentPermissions':
                Log.Add(OwnInherentPermissions(Rec));
            'CommitBehavior':
                Log.Add(OwnCommitBehavior(Rec));
            'ErrorBehavior':
                Log.Add(OwnErrorBehavior(Rec));
            'Obsolete':
                Log.Add(OwnObsolete(Rec));
            'TryFunction':
                if OwnTryFunction(Rec) then;
        end;
    end;

    [NonDebuggable]
    local procedure OwnNonDebuggable(E: Record "BVFC Entry"): Text
    begin
        exit(E.Facts(E));
    end;

    [InherentPermissions(PermissionObjectType::TableData, Database::"BVFC Entry", 'r')]
    local procedure OwnInherentPermissions(E: Record "BVFC Entry"): Text
    begin
        exit(E.Facts(E));
    end;

    [CommitBehavior(CommitBehavior::Ignore)]
    local procedure OwnCommitBehavior(E: Record "BVFC Entry"): Text
    begin
        exit(E.Facts(E));
    end;

    [ErrorBehavior(ErrorBehavior::Collect)]
    local procedure OwnErrorBehavior(E: Record "BVFC Entry"): Text
    begin
        exit(E.Facts(E));
    end;

    [Obsolete('The attribute is under test.', '1.0')]
    local procedure OwnObsolete(E: Record "BVFC Entry"): Text
    begin
        exit(E.Facts(E));
    end;

    [TryFunction]
    local procedure OwnTryFunction(E: Record "BVFC Entry")
    begin
        Log.Add(E.Facts(E));
    end;

}

page 57207 "BVFC Worksheet"
{
    PageType = Worksheet;
    SourceTable = "BVFC Entry";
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
        Log: Codeunit "BVFC Log";

    trigger OnOpenPage()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange("Entry No.", 1);
        Rec.FilterGroup(0);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Result: Text;
    begin
        case Log.GetMode() of
            'NonDebuggable':
                Log.Add(Rec.RowNonDebuggable(Rec));
            'InherentPermissions':
                Log.Add(Rec.RowInherentPermissions(Rec));
            'CommitBehavior':
                Log.Add(Rec.RowCommitBehavior(Rec));
            'ErrorBehavior':
                Log.Add(Rec.RowErrorBehavior(Rec));
            'Obsolete':
                Log.Add(Rec.RowObsolete(Rec));
            'TryFunction':
                if Rec.RowTryFunction(Rec, Result) then
                    Log.Add(Result);
            'ViaNonDebuggable':
                ViaNonDebuggable();
            'ViaInherentPermissions':
                ViaInherentPermissions();
            'ViaCommitBehavior':
                ViaCommitBehavior();
            'ViaErrorBehavior':
                ViaErrorBehavior();
            'ViaObsolete':
                ViaObsolete();
            'ViaTryFunction':
                ViaTryFunction();
        end;
    end;

    [NonDebuggable]
    local procedure ViaNonDebuggable()
    begin
        Log.Add(Rec.RowPlain(Rec));
    end;

    [InherentPermissions(PermissionObjectType::TableData, Database::"BVFC Entry", 'r')]
    local procedure ViaInherentPermissions()
    begin
        Log.Add(Rec.RowPlain(Rec));
    end;

    [CommitBehavior(CommitBehavior::Ignore)]
    local procedure ViaCommitBehavior()
    begin
        Log.Add(Rec.RowPlain(Rec));
    end;

    [ErrorBehavior(ErrorBehavior::Collect)]
    local procedure ViaErrorBehavior()
    begin
        Log.Add(Rec.RowPlain(Rec));
    end;

    [Obsolete('The attribute is under test.', '1.0')]
    local procedure ViaObsolete()
    begin
        Log.Add(Rec.RowPlain(Rec));
    end;

    [TryFunction]
    local procedure ViaTryFunction()
    begin
        Log.Add(Rec.RowPlain(Rec));
    end;

}

page 57208 "BVFC Company Part"
{
    PageType = CardPart;
    SourceTable = Company;
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            field(Key1; Rec.Name) { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "BVFC Log";
    begin
        if Log.GetMode() = 'BVFC Company Part' then
            Log.Add(OwnLocal(Rec) + ' caller g4 set=' + Format(Group4(Rec) <> ''));
    end;

    local procedure OwnLocal(R: Record Company): Text
    begin
        exit('f={' + R.GetFilters() + '} g4={' + Group4(R) + '} key=' + R.CurrentKey() + ' asc=' + Format(R.Ascending()) + ' grp=' + Format(R.FilterGroup()));
    end;

    local procedure Group4(var R: Record Company) Filters: Text
    var
        Group: Integer;
    begin
        Group := R.FilterGroup();
        R.FilterGroup(4);
        Filters := R.GetFilters();
        R.FilterGroup(Group);
    end;
}

page 57209 "BVFC Integer Part"
{
    PageType = CardPart;
    SourceTable = Integer;
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            field(Key1; Rec.Number) { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "BVFC Log";
    begin
        if Log.GetMode() = 'BVFC Integer Part' then
            Log.Add(OwnLocal(Rec) + ' caller g4 set=' + Format(Group4(Rec) <> ''));
    end;

    local procedure OwnLocal(R: Record Integer): Text
    begin
        exit('f={' + R.GetFilters() + '} g4={' + Group4(R) + '} key=' + R.CurrentKey() + ' asc=' + Format(R.Ascending()) + ' grp=' + Format(R.FilterGroup()));
    end;

    local procedure Group4(var R: Record Integer) Filters: Text
    var
        Group: Integer;
    begin
        Group := R.FilterGroup();
        R.FilterGroup(4);
        Filters := R.GetFilters();
        R.FilterGroup(Group);
    end;
}

page 57210 "BVFC Lines Part"
{
    PageType = ListPart;
    SourceTable = "BVFC Buffer";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }

    procedure OfItem(E: Record "BVFC Entry")
    var
        Log: Codeunit "BVFC Log";
    begin
        Log.Add(E.Facts(E));
    end;
}

page 57211 "BVFC Card"
{
    PageType = Card;
    SourceTable = "BVFC Entry";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("Entry No."; Rec."Entry No.") { ApplicationArea = All; }
            part(Lines; "BVFC Lines Part") { ApplicationArea = All; }
            part(CompanyPart; "BVFC Company Part")
            {
                ApplicationArea = All;
                SubPageLink = Name = field("Company Name");
            }
            part(IntegerPart; "BVFC Integer Part")
            {
                ApplicationArea = All;
                SubPageLink = Number = field("Entry No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(LocalToOwn)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    E: Record "BVFC Entry";
                    Log: Codeunit "BVFC Log";
                begin
                    Isolated(E);
                    Log.Add(Own(E));
                end;
            }
            action(KeyToOwn)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    E: Record "BVFC Entry";
                    Log: Codeunit "BVFC Log";
                begin
                    IsolatedKey(E);
                    Log.Add(Own(E));
                end;
            }
            action(KeyToPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    E: Record "BVFC Entry";
                begin
                    IsolatedKey(E);
                    CurrPage.Lines.Page.OfItem(E);
                end;
            }
            action(LocalToPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    E: Record "BVFC Entry";
                begin
                    Isolated(E);
                    CurrPage.Lines.Page.OfItem(E);
                end;
            }
        }
    }

    local procedure Isolated(var E: Record "BVFC Entry")
    var
        Log: Codeunit "BVFC Log";
    begin
        E.SetLevel(E, Log.GetMode());
        E.SetRange("Item Code", 'A');
        E.FindFirst();
    end;

    local procedure IsolatedKey(var E: Record "BVFC Entry")
    var
        Log: Codeunit "BVFC Log";
    begin
        E.SetLevel(E, Log.GetMode());
        E.SetCurrentKey("Item Code");
        E.Get(1);
    end;

    local procedure Own(E: Record "BVFC Entry"): Text
    begin
        exit(E.Facts(E));
    end;
}

page 57212 "BVFC Company Card"
{
    PageType = Card;
    SourceTable = Company;
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            field(Key1; Rec.Name) { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(LocalToOwn)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    R: Record Company;
                    Log: Codeunit "BVFC Log";
                begin
                    R.SetRange(Name, CompanyName());
                    R.FindFirst();
                    Log.Add(Own(R));
                end;
            }
        }
    }

    local procedure Own(R: Record Company): Text
    begin
        exit('f={' + R.GetFilters() + '} key=' + R.CurrentKey() + ' asc=' + Format(R.Ascending()) + ' grp=' + Format(R.FilterGroup()));
    end;
}

page 57213 "BVFC Integer Card"
{
    PageType = Card;
    SourceTable = Integer;
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            field(Key1; Rec.Number) { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(LocalToOwn)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    R: Record Integer;
                    Log: Codeunit "BVFC Log";
                begin
                    R.SetRange(Number, 3, 5);
                    R.FindFirst();
                    Log.Add(Own(R));
                end;
            }
        }
    }

    local procedure Own(R: Record Integer): Text
    begin
        exit('f={' + R.GetFilters() + '} key=' + R.CurrentKey() + ' asc=' + Format(R.Ascending()) + ' grp=' + Format(R.FilterGroup()));
    end;
}

// The calls made in an install trigger. It reads the empty table and writes only the log, with if Insert() then.
codeunit 57215 "BVFC Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Buffer: Record "BVFC Buffer";
        E: Record "BVFC Entry";
        Log: Record "BVFC Install Log";
    begin
        E.SetRange("Item Code", 'A');
        Log."Entry No." := 1;
        Log.Facts := CopyStr(Buffer.OfPlain(E), 1, MaxStrLen(Log.Facts));
        if Log.Insert() then;
        Clear(E);
        E.SetCurrentKey("Item Code");
        Log."Entry No." := 2;
        Log.Facts := CopyStr(Buffer.OfPlain(E), 1, MaxStrLen(Log.Facts));
        if Log.Insert() then;
    end;
}

table 57216 "BVFC Install Log"
{
    DataClassification = SystemMetadata;
    DataPerCompany = false;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Facts; Text[250]) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

codeunit 57214 "BVFC By Value Call Facts"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "BVFC Log";

    local procedure Initialize()
    var
        E: Record "BVFC Entry";
        Third: Record "BVFC Third";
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
    procedure ByValueFacts_OtherTable_CalleeNonDebuggable()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
        Buffer: Record "BVFC Buffer";
    begin
        Initialize();
        E.Prepare(E, 1);
        Observer.Observe('filter', Buffer.OfNonDebuggable(E));
        Clear(E);
        E.Prepare(E, 2);
        Observer.Observe('second key', Buffer.OfNonDebuggable(E));
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_OtherTable_CalleeInherentPermissions()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
        Buffer: Record "BVFC Buffer";
    begin
        Initialize();
        E.Prepare(E, 1);
        Observer.Observe('filter', Buffer.OfInherentPermissions(E));
        Clear(E);
        E.Prepare(E, 2);
        Observer.Observe('second key', Buffer.OfInherentPermissions(E));
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_OtherTable_CalleeCommitBehavior()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
        Buffer: Record "BVFC Buffer";
    begin
        Initialize();
        E.Prepare(E, 1);
        Observer.Observe('filter', Buffer.OfCommitBehavior(E));
        Clear(E);
        E.Prepare(E, 2);
        Observer.Observe('second key', Buffer.OfCommitBehavior(E));
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_OtherTable_CalleeErrorBehavior()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
        Buffer: Record "BVFC Buffer";
    begin
        Initialize();
        E.Prepare(E, 1);
        Observer.Observe('filter', Buffer.OfErrorBehavior(E));
        Clear(E);
        E.Prepare(E, 2);
        Observer.Observe('second key', Buffer.OfErrorBehavior(E));
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_OtherTable_CodeunitCallerNonDebuggable()
    var
        Observer: Codeunit "BP Observer";
        Caller: Codeunit "BVFC Caller";
    begin
        Initialize();
        Observer.Observe('filter', Caller.FromNonDebuggable(1));
        Observer.Observe('second key', Caller.FromNonDebuggable(2));
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_OtherTable_CodeunitCallerInherentPermissions()
    var
        Observer: Codeunit "BP Observer";
        Caller: Codeunit "BVFC Caller";
    begin
        Initialize();
        Observer.Observe('filter', Caller.FromInherentPermissions(1));
        Observer.Observe('second key', Caller.FromInherentPermissions(2));
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_OtherTable_CodeunitCallerCommitBehavior()
    var
        Observer: Codeunit "BP Observer";
        Caller: Codeunit "BVFC Caller";
    begin
        Initialize();
        Observer.Observe('filter', Caller.FromCommitBehavior(1));
        Observer.Observe('second key', Caller.FromCommitBehavior(2));
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_OtherTable_CodeunitCallerErrorBehavior()
    var
        Observer: Codeunit "BP Observer";
        Caller: Codeunit "BVFC Caller";
    begin
        Initialize();
        Observer.Observe('filter', Caller.FromErrorBehavior(1));
        Observer.Observe('second key', Caller.FromErrorBehavior(2));
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_OtherTable_CodeunitCallerObsolete()
    var
        Observer: Codeunit "BP Observer";
        Caller: Codeunit "BVFC Caller";
    begin
        Initialize();
        Observer.Observe('filter', Caller.FromObsolete(1));
        Observer.Observe('second key', Caller.FromObsolete(2));
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_OtherTable_FromOnInstallAppPerCompany()
    var
        Observer: Codeunit "BP Observer";
        Installed: Record "BVFC Install Log";
    begin
        Initialize();
        Installed.Get(1);
        Observer.Observe('filter', Installed.Facts);
        Installed.Get(2);
        Observer.Observe('second key', Installed.Facts);
        Observer.Expect('filter', 'id=0 f={} n=0 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'id=0 f={} n=0 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_OtherTable_ReadIsolation_SecondKeyNoFilter()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
        Buffer: Record "BVFC Buffer";
    begin
        Initialize();
        Clear(E);
        E.ReadIsolation := IsolationLevel::ReadUncommitted;
        E.Prepare(E, 2);
        Observer.Observe('ReadUncommitted', Buffer.OfPlain(E));
        Clear(E);
        E.ReadIsolation := IsolationLevel::ReadCommitted;
        E.Prepare(E, 2);
        Observer.Observe('ReadCommitted', Buffer.OfPlain(E));
        Clear(E);
        E.ReadIsolation := IsolationLevel::RepeatableRead;
        E.Prepare(E, 2);
        Observer.Observe('RepeatableRead', Buffer.OfPlain(E));
        Clear(E);
        E.ReadIsolation := IsolationLevel::UpdLock;
        E.Prepare(E, 2);
        Observer.Observe('UpdLock', Buffer.OfPlain(E));
        Observer.Expect('ReadUncommitted', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('ReadCommitted', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('RepeatableRead', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('UpdLock', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_OtherTable_ReadIsolation_SecondKeyDescending()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
        Buffer: Record "BVFC Buffer";
    begin
        Initialize();
        Clear(E);
        E.PrepareState(E, 'ReadUncommitted', 'Descending');
        Observer.Observe('ReadUncommitted', Buffer.OfState(E));
        Clear(E);
        E.PrepareState(E, 'ReadCommitted', 'Descending');
        Observer.Observe('ReadCommitted', Buffer.OfState(E));
        Clear(E);
        E.PrepareState(E, 'RepeatableRead', 'Descending');
        Observer.Observe('RepeatableRead', Buffer.OfState(E));
        Clear(E);
        E.PrepareState(E, 'UpdLock', 'Descending');
        Observer.Observe('UpdLock', Buffer.OfState(E));
        Observer.Expect('ReadUncommitted', 'loaded=Yes id=1 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Expect('ReadCommitted', 'loaded=Yes id=1 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Expect('RepeatableRead', 'loaded=Yes id=1 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Expect('UpdLock', 'loaded=Yes id=1 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_OtherTable_ReadIsolation_SecondKeyDescending_FromThirdTable()
    var
        Observer: Codeunit "BP Observer";
        Third: Record "BVFC Third";
    begin
        Initialize();
        Observer.Observe('ReadUncommitted', Third.FromState('ReadUncommitted', 'Descending'));
        Observer.Observe('ReadCommitted', Third.FromState('ReadCommitted', 'Descending'));
        Observer.Observe('RepeatableRead', Third.FromState('RepeatableRead', 'Descending'));
        Observer.Observe('UpdLock', Third.FromState('UpdLock', 'Descending'));
        Observer.Expect('ReadUncommitted', 'loaded=Yes id=1 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Expect('ReadCommitted', 'loaded=Yes id=1 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Expect('RepeatableRead', 'loaded=Yes id=1 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Expect('UpdLock', 'loaded=Yes id=1 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_OtherTable_SetLoadFieldsBeforeRead_SecondKeyNoFilter()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
        Buffer: Record "BVFC Buffer";
    begin
        Initialize();
        Clear(E);
        E.PrepareState(E, '', 'LoadBeforeRead');
        Observer.Observe('Default', Buffer.OfState(E));
        Observer.Expect('Default', 'loaded=No id=1 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_OtherTable_SetLoadFieldsBeforeRead_SecondKeyNoFilter_FromThirdTable()
    var
        Observer: Codeunit "BP Observer";
        Third: Record "BVFC Third";
    begin
        Initialize();
        Observer.Observe('Default', Third.FromState('', 'LoadBeforeRead'));
        Observer.Expect('Default', 'loaded=No id=1 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_OtherTable_SetLoadFieldsWithoutRead_SecondKeyNoFilter()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
        Buffer: Record "BVFC Buffer";
    begin
        Initialize();
        Clear(E);
        E.PrepareState(E, '', 'LoadWithoutRead');
        Observer.Observe('Default', Buffer.OfState(E));
        Observer.Expect('Default', 'loaded=No id=0 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_OtherTable_SetLoadFieldsWithoutRead_SecondKeyNoFilter_FromThirdTable()
    var
        Observer: Codeunit "BP Observer";
        Third: Record "BVFC Third";
    begin
        Initialize();
        Observer.Observe('Default', Third.FromState('', 'LoadWithoutRead'));
        Observer.Expect('Default', 'loaded=No id=0 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_OtherTable_SetAutoCalcFields_SecondKeyNoFilter()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
        Buffer: Record "BVFC Buffer";
    begin
        Initialize();
        Clear(E);
        E.PrepareState(E, '', 'AutoCalc');
        Observer.Observe('Default', Buffer.OfState(E));
        E.FindLast();
        Observer.Observe('caller', Format(E."Item Entries"));
        Observer.Expect('Default', 'loaded=Yes id=1 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Expect('caller', '2');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_OtherTable_SetAutoCalcFields_SecondKeyNoFilter_FromThirdTable()
    var
        Observer: Codeunit "BP Observer";
        Third: Record "BVFC Third";
    begin
        Initialize();
        Observer.Observe('Default', Third.FromState('', 'AutoCalc'));
        Observer.Expect('Default', 'loaded=Yes id=1 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_OtherTable_ReadIsolation_SetLoadFieldsBeforeRead_SecondKeyNoFilter()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
        Buffer: Record "BVFC Buffer";
    begin
        Initialize();
        Clear(E);
        E.PrepareState(E, 'ReadUncommitted', 'LoadBeforeRead');
        Observer.Observe('ReadUncommitted', Buffer.OfState(E));
        Clear(E);
        E.PrepareState(E, 'ReadCommitted', 'LoadBeforeRead');
        Observer.Observe('ReadCommitted', Buffer.OfState(E));
        Clear(E);
        E.PrepareState(E, 'RepeatableRead', 'LoadBeforeRead');
        Observer.Observe('RepeatableRead', Buffer.OfState(E));
        Clear(E);
        E.PrepareState(E, 'UpdLock', 'LoadBeforeRead');
        Observer.Observe('UpdLock', Buffer.OfState(E));
        Observer.Expect('ReadUncommitted', 'loaded=No id=1 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Expect('ReadCommitted', 'loaded=No id=1 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Expect('RepeatableRead', 'loaded=No id=1 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Expect('UpdLock', 'loaded=No id=1 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_OtherTable_ReadIsolation_SetLoadFieldsBeforeRead_SecondKeyNoFilter_FromThirdTable()
    var
        Observer: Codeunit "BP Observer";
        Third: Record "BVFC Third";
    begin
        Initialize();
        Observer.Observe('ReadUncommitted', Third.FromState('ReadUncommitted', 'LoadBeforeRead'));
        Observer.Observe('ReadCommitted', Third.FromState('ReadCommitted', 'LoadBeforeRead'));
        Observer.Observe('RepeatableRead', Third.FromState('RepeatableRead', 'LoadBeforeRead'));
        Observer.Observe('UpdLock', Third.FromState('UpdLock', 'LoadBeforeRead'));
        Observer.Expect('ReadUncommitted', 'loaded=No id=1 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Expect('ReadCommitted', 'loaded=No id=1 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Expect('RepeatableRead', 'loaded=No id=1 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Expect('UpdLock', 'loaded=No id=1 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_OtherTable_ReadIsolation_SetLoadFieldsAfterRead_SecondKeyNoFilter()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
        Buffer: Record "BVFC Buffer";
    begin
        Initialize();
        Clear(E);
        E.PrepareState(E, 'ReadUncommitted', 'LoadAfterRead');
        Observer.Observe('ReadUncommitted', Buffer.OfState(E));
        Clear(E);
        E.PrepareState(E, 'ReadCommitted', 'LoadAfterRead');
        Observer.Observe('ReadCommitted', Buffer.OfState(E));
        Clear(E);
        E.PrepareState(E, 'RepeatableRead', 'LoadAfterRead');
        Observer.Observe('RepeatableRead', Buffer.OfState(E));
        Clear(E);
        E.PrepareState(E, 'UpdLock', 'LoadAfterRead');
        Observer.Observe('UpdLock', Buffer.OfState(E));
        Observer.Expect('ReadUncommitted', 'loaded=Yes id=1 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Expect('ReadCommitted', 'loaded=Yes id=1 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Expect('RepeatableRead', 'loaded=Yes id=1 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Expect('UpdLock', 'loaded=Yes id=1 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_OtherTable_ReadIsolation_SetLoadFieldsAfterRead_SecondKeyNoFilter_FromThirdTable()
    var
        Observer: Codeunit "BP Observer";
        Third: Record "BVFC Third";
    begin
        Initialize();
        Observer.Observe('ReadUncommitted', Third.FromState('ReadUncommitted', 'LoadAfterRead'));
        Observer.Observe('ReadCommitted', Third.FromState('ReadCommitted', 'LoadAfterRead'));
        Observer.Observe('RepeatableRead', Third.FromState('RepeatableRead', 'LoadAfterRead'));
        Observer.Observe('UpdLock', Third.FromState('UpdLock', 'LoadAfterRead'));
        Observer.Expect('ReadUncommitted', 'loaded=Yes id=1 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Expect('ReadCommitted', 'loaded=Yes id=1 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Expect('RepeatableRead', 'loaded=Yes id=1 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Expect('UpdLock', 'loaded=Yes id=1 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_OtherTable_ReadIsolation_SetLoadFieldsWithoutRead_SecondKeyNoFilter()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
        Buffer: Record "BVFC Buffer";
    begin
        Initialize();
        Clear(E);
        E.PrepareState(E, 'ReadUncommitted', 'LoadWithoutRead');
        Observer.Observe('ReadUncommitted', Buffer.OfState(E));
        Clear(E);
        E.PrepareState(E, 'ReadCommitted', 'LoadWithoutRead');
        Observer.Observe('ReadCommitted', Buffer.OfState(E));
        Clear(E);
        E.PrepareState(E, 'RepeatableRead', 'LoadWithoutRead');
        Observer.Observe('RepeatableRead', Buffer.OfState(E));
        Clear(E);
        E.PrepareState(E, 'UpdLock', 'LoadWithoutRead');
        Observer.Observe('UpdLock', Buffer.OfState(E));
        Observer.Expect('ReadUncommitted', 'loaded=No id=0 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Expect('ReadCommitted', 'loaded=No id=0 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Expect('RepeatableRead', 'loaded=No id=0 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Expect('UpdLock', 'loaded=No id=0 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_OtherTable_ReadIsolation_SetLoadFieldsWithoutRead_SecondKeyNoFilter_FromThirdTable()
    var
        Observer: Codeunit "BP Observer";
        Third: Record "BVFC Third";
    begin
        Initialize();
        Observer.Observe('ReadUncommitted', Third.FromState('ReadUncommitted', 'LoadWithoutRead'));
        Observer.Observe('ReadCommitted', Third.FromState('ReadCommitted', 'LoadWithoutRead'));
        Observer.Observe('RepeatableRead', Third.FromState('RepeatableRead', 'LoadWithoutRead'));
        Observer.Observe('UpdLock', Third.FromState('UpdLock', 'LoadWithoutRead'));
        Observer.Expect('ReadUncommitted', 'loaded=No id=0 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Expect('ReadCommitted', 'loaded=No id=0 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Expect('RepeatableRead', 'loaded=No id=0 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Expect('UpdLock', 'loaded=No id=0 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_OtherTable_ReadIsolation_SetAutoCalcFields_SecondKeyNoFilter()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
        Buffer: Record "BVFC Buffer";
    begin
        Initialize();
        Clear(E);
        E.PrepareState(E, 'ReadUncommitted', 'AutoCalc');
        Observer.Observe('ReadUncommitted', Buffer.OfState(E));
        Clear(E);
        E.PrepareState(E, 'ReadCommitted', 'AutoCalc');
        Observer.Observe('ReadCommitted', Buffer.OfState(E));
        Clear(E);
        E.PrepareState(E, 'RepeatableRead', 'AutoCalc');
        Observer.Observe('RepeatableRead', Buffer.OfState(E));
        Clear(E);
        E.PrepareState(E, 'UpdLock', 'AutoCalc');
        Observer.Observe('UpdLock', Buffer.OfState(E));
        E.FindLast();
        Observer.Observe('caller', Format(E."Item Entries"));
        Observer.Expect('ReadUncommitted', 'loaded=Yes id=1 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Expect('ReadCommitted', 'loaded=Yes id=1 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Expect('RepeatableRead', 'loaded=Yes id=1 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Expect('UpdLock', 'loaded=Yes id=1 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Expect('caller', '2');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_OtherTable_ReadIsolation_SetAutoCalcFields_SecondKeyNoFilter_FromThirdTable()
    var
        Observer: Codeunit "BP Observer";
        Third: Record "BVFC Third";
    begin
        Initialize();
        Observer.Observe('ReadUncommitted', Third.FromState('ReadUncommitted', 'AutoCalc'));
        Observer.Observe('ReadCommitted', Third.FromState('ReadCommitted', 'AutoCalc'));
        Observer.Observe('RepeatableRead', Third.FromState('RepeatableRead', 'AutoCalc'));
        Observer.Observe('UpdLock', Third.FromState('UpdLock', 'AutoCalc'));
        Observer.Expect('ReadUncommitted', 'loaded=Yes id=1 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Expect('ReadCommitted', 'loaded=Yes id=1 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Expect('RepeatableRead', 'loaded=Yes id=1 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Expect('UpdLock', 'loaded=Yes id=1 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_OtherTable_SetLoadFieldsAfterRead_SecondKeyNoFilter_FromThirdTable()
    var
        Observer: Codeunit "BP Observer";
        Third: Record "BVFC Third";
    begin
        Initialize();
        Observer.Observe('Default', Third.FromState('', 'LoadAfterRead'));
        Observer.Expect('Default', 'loaded=Yes id=1 f={} n=4 key=Entry No. asc=Yes grp=0 loaded=Yes calc=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_OtherTable_ReadIsolation_SecondKeyNoFilter_FromThirdTable()
    var
        Observer: Codeunit "BP Observer";
        Third: Record "BVFC Third";
    begin
        Initialize();
        Observer.Observe('second key', Third.FromIsolated());
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_OtherTable_SetLoadFieldsAfterRead_SecondKeyNoFilter()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
        Buffer: Record "BVFC Buffer";
    begin
        Initialize();
        E.Prepare(E, 2);
        E.SetLoadFields("Company Name");
        Observer.Observe('second key', Buffer.OfPlain(E));
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_OtherTable_ThirdTableCallerNonDebuggable()
    var
        Observer: Codeunit "BP Observer";
        Third: Record "BVFC Third";
    begin
        Initialize();
        Observer.Observe('filter', Third.FromNonDebuggable(1));
        Observer.Observe('second key', Third.FromNonDebuggable(2));
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_OtherTable_ThirdTableCallerInherentPermissions()
    var
        Observer: Codeunit "BP Observer";
        Third: Record "BVFC Third";
    begin
        Initialize();
        Observer.Observe('filter', Third.FromInherentPermissions(1));
        Observer.Observe('second key', Third.FromInherentPermissions(2));
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_OtherTable_ThirdTableCallerCommitBehavior()
    var
        Observer: Codeunit "BP Observer";
        Third: Record "BVFC Third";
    begin
        Initialize();
        Observer.Observe('filter', Third.FromCommitBehavior(1));
        Observer.Observe('second key', Third.FromCommitBehavior(2));
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_OtherTable_ThirdTableCallerErrorBehavior()
    var
        Observer: Codeunit "BP Observer";
        Third: Record "BVFC Third";
    begin
        Initialize();
        Observer.Observe('filter', Third.FromErrorBehavior(1));
        Observer.Observe('second key', Third.FromErrorBehavior(2));
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_OtherTable_ThirdTableCallerTryFunction()
    var
        Observer: Codeunit "BP Observer";
        Third: Record "BVFC Third";
        Result: Text;
    begin
        Initialize();
        if Third.FromTryFunction(1, Result) then
            Observer.Observe('filter', Result);
        Third.FromTryFunction(2, Result);
        Observer.Observe('second key', Result);
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_OtherTable_ThirdTableOnValidate()
    var
        Observer: Codeunit "BP Observer";
        Third: Record "BVFC Third";
    begin
        Initialize();
        Third."Line No." := 1;
        Third.Insert(false);
        Log.Arm(1, '');
        Third.Validate(Mode, 1);
        Observer.Observe('filter', Log.Take());
        Third."Line No." := 2;
        Third.Insert(false);
        Log.Arm(2, '');
        Third.Validate(Mode, 1);
        Observer.Observe('second key', Log.Take());
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_OtherTable_ThirdTableOnModify()
    var
        Observer: Codeunit "BP Observer";
        Third: Record "BVFC Third";
    begin
        Initialize();
        Third."Line No." := 1;
        Third.Insert(false);
        Log.Arm(1, '');
        Third.Modify(true);
        Observer.Observe('filter', Log.Take());
        Third."Line No." := 2;
        Third.Insert(false);
        Log.Arm(2, '');
        Third.Modify(true);
        Observer.Observe('second key', Log.Take());
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_OtherTable_ThirdTableOnDelete()
    var
        Observer: Codeunit "BP Observer";
        Third: Record "BVFC Third";
    begin
        Initialize();
        Third."Line No." := 1;
        Third.Insert(false);
        Log.Arm(1, '');
        Third.Delete(true);
        Observer.Observe('filter', Log.Take());
        Third."Line No." := 2;
        Third.Insert(false);
        Log.Arm(2, '');
        Third.Delete(true);
        Observer.Observe('second key', Log.Take());
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_OtherTable_ThirdTableOnRename()
    var
        Observer: Codeunit "BP Observer";
        Third: Record "BVFC Third";
    begin
        Initialize();
        Third."Line No." := 1;
        Third.Insert(false);
        Log.Arm(1, '');
        Third.Rename(Third."Line No." + 10);
        Observer.Observe('filter', Log.Take());
        Third."Line No." := 2;
        Third.Insert(false);
        Log.Arm(2, '');
        Third.Rename(Third."Line No." + 10);
        Observer.Observe('second key', Log.Take());
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_OtherTable_FirstOfTwoParameters()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
        Buffer: Record "BVFC Buffer";
    begin
        Initialize();
        E.Prepare(E, 1);
        Observer.Observe('filter', Buffer.OfFirstOfTwo(E, 7));
        Clear(E);
        E.Prepare(E, 2);
        Observer.Observe('second key', Buffer.OfFirstOfTwo(E, 7));
        Observer.Expect('filter', '7 id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', '7 id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_OtherTable_FirstOfThreeParameters()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
        Buffer: Record "BVFC Buffer";
        Result: Text;
    begin
        Initialize();
        E.Prepare(E, 1);
        Buffer.OfFirstOfThree(E, Result, 'T');
        Observer.Observe('filter', Result);
        Clear(E);
        E.Prepare(E, 2);
        Buffer.OfFirstOfThree(E, Result, 'T');
        Observer.Observe('second key', Result);
        Observer.Expect('filter', 'T id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'T id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_OtherTable_MarkedOnlyWithoutMark()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
        Buffer: Record "BVFC Buffer";
    begin
        Initialize();
        E.Get(1);
        E.MarkedOnly(true);
        Observer.Observe('caller before', Format(E.Count()));
        Observer.Observe('no filter', Buffer.OfPlain(E));
        E.SetRange("Item Code", 'A');
        Observer.Observe('filter', Buffer.OfPlain(E));
        Observer.Expect('caller before', '0');
        Observer.Expect('no filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HandleMessage')]
    procedure ByValueFacts_OtherTable_TestMethodWithHandler()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
        Buffer: Record "BVFC Buffer";
    begin
        Initialize();
        E.Prepare(E, 1);
        Message('handled');
        Observer.Observe('filter', Buffer.OfPlain(E));
        Clear(E);
        E.Prepare(E, 2);
        Observer.Observe('second key', Buffer.OfPlain(E));
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_OtherTable_SystemTable()
    var
        Observer: Codeunit "BP Observer";
        C: Record Company;
        Buffer: Record "BVFC Buffer";
    begin
        Initialize();
        C.SetRange(Name, CompanyName());
        C.FindFirst();
        Observer.Observe('filter', Buffer.OfCompany(C));
        Observer.Expect('filter', 'named=Yes f={} key=Name asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_OtherTable_VirtualTable()
    var
        Observer: Codeunit "BP Observer";
        F: Record Field;
        Buffer: Record "BVFC Buffer";
    begin
        Initialize();
        F.SetRange(TableNo, Database::"BVFC Entry");
        F.FindFirst();
        Observer.Observe('filter', Buffer.OfField(F));
        Observer.Expect('filter', 'no=1 f={} key=TableNo,No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_Table_CalleeNonDebuggable()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
    begin
        Initialize();
        Observer.Observe('filter', E.ToCalleeNonDebuggable(1));
        Observer.Observe('second key', E.ToCalleeNonDebuggable(2));
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_Table_CallerNonDebuggable()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
    begin
        Initialize();
        Observer.Observe('filter', E.CallerNonDebuggable(1));
        Observer.Observe('second key', E.CallerNonDebuggable(2));
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_Table_CalleeInherentPermissions()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
    begin
        Initialize();
        Observer.Observe('filter', E.ToCalleeInherentPermissions(1));
        Observer.Observe('second key', E.ToCalleeInherentPermissions(2));
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_Table_CallerInherentPermissions()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
    begin
        Initialize();
        Observer.Observe('filter', E.CallerInherentPermissions(1));
        Observer.Observe('second key', E.CallerInherentPermissions(2));
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_Table_CalleeCommitBehavior()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
    begin
        Initialize();
        Observer.Observe('filter', E.ToCalleeCommitBehavior(1));
        Observer.Observe('second key', E.ToCalleeCommitBehavior(2));
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_Table_CallerCommitBehavior()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
    begin
        Initialize();
        Observer.Observe('filter', E.CallerCommitBehavior(1));
        Observer.Observe('second key', E.CallerCommitBehavior(2));
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_Table_CalleeErrorBehavior()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
    begin
        Initialize();
        Observer.Observe('filter', E.ToCalleeErrorBehavior(1));
        Observer.Observe('second key', E.ToCalleeErrorBehavior(2));
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_Table_CallerErrorBehavior()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
    begin
        Initialize();
        Observer.Observe('filter', E.CallerErrorBehavior(1));
        Observer.Observe('second key', E.CallerErrorBehavior(2));
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_Table_FirstOfThreeParameters()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
    begin
        Initialize();
        Observer.Observe('filter', E.ToFirst(1));
        Observer.Observe('second key', E.ToFirst(2));
        Observer.Expect('filter', 'tag 2 id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'tag 2 id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_TableExt_CalleeNonDebuggable()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
    begin
        Initialize();
        Observer.Observe('filter', E.ToCalleeNonDebuggableX(1));
        Observer.Observe('second key', E.ToCalleeNonDebuggableX(2));
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_TableExt_CallerNonDebuggable()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
    begin
        Initialize();
        Observer.Observe('filter', E.CallerNonDebuggableX(1));
        Observer.Observe('second key', E.CallerNonDebuggableX(2));
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_TableExt_CalleeInherentPermissions()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
    begin
        Initialize();
        Observer.Observe('filter', E.ToCalleeInherentPermissionsX(1));
        Observer.Observe('second key', E.ToCalleeInherentPermissionsX(2));
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_TableExt_CallerInherentPermissions()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
    begin
        Initialize();
        Observer.Observe('filter', E.CallerInherentPermissionsX(1));
        Observer.Observe('second key', E.CallerInherentPermissionsX(2));
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_TableExt_CalleeCommitBehavior()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
    begin
        Initialize();
        Observer.Observe('filter', E.ToCalleeCommitBehaviorX(1));
        Observer.Observe('second key', E.ToCalleeCommitBehaviorX(2));
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_TableExt_CallerCommitBehavior()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
    begin
        Initialize();
        Observer.Observe('filter', E.CallerCommitBehaviorX(1));
        Observer.Observe('second key', E.CallerCommitBehaviorX(2));
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_TableExt_CalleeErrorBehavior()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
    begin
        Initialize();
        Observer.Observe('filter', E.ToCalleeErrorBehaviorX(1));
        Observer.Observe('second key', E.ToCalleeErrorBehaviorX(2));
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_TableExt_CallerErrorBehavior()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
    begin
        Initialize();
        Observer.Observe('filter', E.CallerErrorBehaviorX(1));
        Observer.Observe('second key', E.CallerErrorBehaviorX(2));
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_TableExt_FirstOfThreeParameters()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
    begin
        Initialize();
        Observer.Observe('filter', E.ToFirstX(1));
        Observer.Observe('second key', E.ToFirstX(2));
        Observer.Expect('filter', 'tag 2 id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('second key', 'tag 2 id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_List_OwnProcedureNonDebuggable()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
        List: TestPage "BVFC List";
    begin
        Initialize();
        E.SetCurrentKey("Item Code");
        E.SetRange("Entry No.", 1, 2);
        Log.Arm(1, 'NonDebuggable');
        List.Trap();
        Page.Run(Page::"BVFC List", E);
        Observer.Observe('filter', Log.Take());
        List.Close();
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_List_OwnProcedureInherentPermissions()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
        List: TestPage "BVFC List";
    begin
        Initialize();
        E.SetCurrentKey("Item Code");
        E.SetRange("Entry No.", 1, 2);
        Log.Arm(1, 'InherentPermissions');
        List.Trap();
        Page.Run(Page::"BVFC List", E);
        Observer.Observe('filter', Log.Take());
        List.Close();
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_List_OwnProcedureCommitBehavior()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
        List: TestPage "BVFC List";
    begin
        Initialize();
        E.SetCurrentKey("Item Code");
        E.SetRange("Entry No.", 1, 2);
        Log.Arm(1, 'CommitBehavior');
        List.Trap();
        Page.Run(Page::"BVFC List", E);
        Observer.Observe('filter', Log.Take());
        List.Close();
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_List_OwnProcedureErrorBehavior()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
        List: TestPage "BVFC List";
    begin
        Initialize();
        E.SetCurrentKey("Item Code");
        E.SetRange("Entry No.", 1, 2);
        Log.Arm(1, 'ErrorBehavior');
        List.Trap();
        Page.Run(Page::"BVFC List", E);
        Observer.Observe('filter', Log.Take());
        List.Close();
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_List_OwnProcedureObsolete()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
        List: TestPage "BVFC List";
    begin
        Initialize();
        E.SetCurrentKey("Item Code");
        E.SetRange("Entry No.", 1, 2);
        Log.Arm(1, 'Obsolete');
        List.Trap();
        Page.Run(Page::"BVFC List", E);
        Observer.Observe('filter', Log.Take());
        List.Close();
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_List_OwnProcedureTryFunction()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
        List: TestPage "BVFC List";
    begin
        Initialize();
        E.SetCurrentKey("Item Code");
        E.SetRange("Entry No.", 1, 2);
        Log.Arm(1, 'TryFunction');
        List.Trap();
        Page.Run(Page::"BVFC List", E);
        Observer.Observe('filter', Log.Take());
        List.Close();
        Observer.Expect('filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_Worksheet_RowProcedureNonDebuggable()
    var
        Observer: Codeunit "BP Observer";
        Worksheet: TestPage "BVFC Worksheet";
    begin
        Initialize();
        Log.Arm(1, 'NonDebuggable');
        Worksheet.OpenEdit();
        Observer.Observe('group 2 filter', Log.Take());
        Worksheet.Close();
        Observer.Expect('group 2 filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_Worksheet_RowProcedureInherentPermissions()
    var
        Observer: Codeunit "BP Observer";
        Worksheet: TestPage "BVFC Worksheet";
    begin
        Initialize();
        Log.Arm(1, 'InherentPermissions');
        Worksheet.OpenEdit();
        Observer.Observe('group 2 filter', Log.Take());
        Worksheet.Close();
        Observer.Expect('group 2 filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_Worksheet_RowProcedureCommitBehavior()
    var
        Observer: Codeunit "BP Observer";
        Worksheet: TestPage "BVFC Worksheet";
    begin
        Initialize();
        Log.Arm(1, 'CommitBehavior');
        Worksheet.OpenEdit();
        Observer.Observe('group 2 filter', Log.Take());
        Worksheet.Close();
        Observer.Expect('group 2 filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_Worksheet_RowProcedureErrorBehavior()
    var
        Observer: Codeunit "BP Observer";
        Worksheet: TestPage "BVFC Worksheet";
    begin
        Initialize();
        Log.Arm(1, 'ErrorBehavior');
        Worksheet.OpenEdit();
        Observer.Observe('group 2 filter', Log.Take());
        Worksheet.Close();
        Observer.Expect('group 2 filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_Worksheet_RowProcedureObsolete()
    var
        Observer: Codeunit "BP Observer";
        Worksheet: TestPage "BVFC Worksheet";
    begin
        Initialize();
        Log.Arm(1, 'Obsolete');
        Worksheet.OpenEdit();
        Observer.Observe('group 2 filter', Log.Take());
        Worksheet.Close();
        Observer.Expect('group 2 filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_Worksheet_ViaProcedureNonDebuggable()
    var
        Observer: Codeunit "BP Observer";
        Worksheet: TestPage "BVFC Worksheet";
    begin
        Initialize();
        Log.Arm(1, 'ViaNonDebuggable');
        Worksheet.OpenEdit();
        Observer.Observe('group 2 filter', Log.Take());
        Worksheet.Close();
        Observer.Expect('group 2 filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_Worksheet_ViaProcedureInherentPermissions()
    var
        Observer: Codeunit "BP Observer";
        Worksheet: TestPage "BVFC Worksheet";
    begin
        Initialize();
        Log.Arm(1, 'ViaInherentPermissions');
        Worksheet.OpenEdit();
        Observer.Observe('group 2 filter', Log.Take());
        Worksheet.Close();
        Observer.Expect('group 2 filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_Worksheet_ViaProcedureCommitBehavior()
    var
        Observer: Codeunit "BP Observer";
        Worksheet: TestPage "BVFC Worksheet";
    begin
        Initialize();
        Log.Arm(1, 'ViaCommitBehavior');
        Worksheet.OpenEdit();
        Observer.Observe('group 2 filter', Log.Take());
        Worksheet.Close();
        Observer.Expect('group 2 filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_Worksheet_ViaProcedureErrorBehavior()
    var
        Observer: Codeunit "BP Observer";
        Worksheet: TestPage "BVFC Worksheet";
    begin
        Initialize();
        Log.Arm(1, 'ViaErrorBehavior');
        Worksheet.OpenEdit();
        Observer.Observe('group 2 filter', Log.Take());
        Worksheet.Close();
        Observer.Expect('group 2 filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_Worksheet_ViaProcedureObsolete()
    var
        Observer: Codeunit "BP Observer";
        Worksheet: TestPage "BVFC Worksheet";
    begin
        Initialize();
        Log.Arm(1, 'ViaObsolete');
        Worksheet.OpenEdit();
        Observer.Observe('group 2 filter', Log.Take());
        Worksheet.Close();
        Observer.Expect('group 2 filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_Worksheet_ViaProcedureTryFunction()
    var
        Observer: Codeunit "BP Observer";
        Worksheet: TestPage "BVFC Worksheet";
    begin
        Initialize();
        Log.Arm(1, 'ViaTryFunction');
        Worksheet.OpenEdit();
        Observer.Observe('group 2 filter', Log.Take());
        Worksheet.Close();
        Observer.Expect('group 2 filter', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_CardPart_Company()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
        Card: TestPage "BVFC Card";
    begin
        Initialize();
        E.Get(1);
        Log.Arm(1, 'BVFC Company Part');
        Card.Trap();
        Page.Run(Page::"BVFC Card", E);
        Observer.Observe('link filter', Log.Take());
        Card.Close();
        Observer.Expect('link filter', 'f={} g4={} key=Name asc=Yes grp=0 caller g4 set=Yes');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_CardPart_Integer()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
        Card: TestPage "BVFC Card";
    begin
        Initialize();
        E.Get(1);
        Log.Arm(1, 'BVFC Integer Part');
        Card.Trap();
        Page.Run(Page::"BVFC Card", E);
        Observer.Observe('link filter', Log.Take());
        Card.Close();
        Observer.Expect('link filter', 'f={} g4={} key=Number asc=Yes grp=0 caller g4 set=Yes');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_Card_ReadIsolation_LocalToOwn()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
        Card: TestPage "BVFC Card";
    begin
        Initialize();
        E.Get(1);
        Card.Trap();
        Page.Run(Page::"BVFC Card", E);
        Log.Arm(1, 'ReadUncommitted');
        Card.LocalToOwn.Invoke();
        Observer.Observe('ReadUncommitted', Log.Take());
        Log.Arm(1, 'ReadCommitted');
        Card.LocalToOwn.Invoke();
        Observer.Observe('ReadCommitted', Log.Take());
        Log.Arm(1, 'RepeatableRead');
        Card.LocalToOwn.Invoke();
        Observer.Observe('RepeatableRead', Log.Take());
        Log.Arm(1, 'UpdLock');
        Card.LocalToOwn.Invoke();
        Observer.Observe('UpdLock', Log.Take());
        Card.Close();
        Observer.Expect('ReadUncommitted', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('ReadCommitted', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('RepeatableRead', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('UpdLock', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_Card_ReadIsolation_LocalToPart()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
        Card: TestPage "BVFC Card";
    begin
        Initialize();
        E.Get(1);
        Card.Trap();
        Page.Run(Page::"BVFC Card", E);
        Log.Arm(1, 'ReadUncommitted');
        Card.LocalToPart.Invoke();
        Observer.Observe('ReadUncommitted', Log.Take());
        Log.Arm(1, 'ReadCommitted');
        Card.LocalToPart.Invoke();
        Observer.Observe('ReadCommitted', Log.Take());
        Log.Arm(1, 'RepeatableRead');
        Card.LocalToPart.Invoke();
        Observer.Observe('RepeatableRead', Log.Take());
        Log.Arm(1, 'UpdLock');
        Card.LocalToPart.Invoke();
        Observer.Observe('UpdLock', Log.Take());
        Card.Close();
        Observer.Expect('ReadUncommitted', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('ReadCommitted', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('RepeatableRead', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('UpdLock', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_Card_ReadIsolation_SecondKeyNoFilter_LocalToOwn()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
        Card: TestPage "BVFC Card";
    begin
        Initialize();
        E.Get(1);
        Card.Trap();
        Page.Run(Page::"BVFC Card", E);
        Log.Arm(1, 'ReadUncommitted');
        Card.KeyToOwn.Invoke();
        Observer.Observe('ReadUncommitted', Log.Take());
        Log.Arm(1, 'ReadCommitted');
        Card.KeyToOwn.Invoke();
        Observer.Observe('ReadCommitted', Log.Take());
        Log.Arm(1, 'RepeatableRead');
        Card.KeyToOwn.Invoke();
        Observer.Observe('RepeatableRead', Log.Take());
        Log.Arm(1, 'UpdLock');
        Card.KeyToOwn.Invoke();
        Observer.Observe('UpdLock', Log.Take());
        Card.Close();
        Observer.Expect('ReadUncommitted', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('ReadCommitted', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('RepeatableRead', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('UpdLock', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_Card_ReadIsolation_SecondKeyNoFilter_LocalToPart()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
        Card: TestPage "BVFC Card";
    begin
        Initialize();
        E.Get(1);
        Card.Trap();
        Page.Run(Page::"BVFC Card", E);
        Log.Arm(1, 'ReadUncommitted');
        Card.KeyToPart.Invoke();
        Observer.Observe('ReadUncommitted', Log.Take());
        Log.Arm(1, 'ReadCommitted');
        Card.KeyToPart.Invoke();
        Observer.Observe('ReadCommitted', Log.Take());
        Log.Arm(1, 'RepeatableRead');
        Card.KeyToPart.Invoke();
        Observer.Observe('RepeatableRead', Log.Take());
        Log.Arm(1, 'UpdLock');
        Card.KeyToPart.Invoke();
        Observer.Observe('UpdLock', Log.Take());
        Card.Close();
        Observer.Expect('ReadUncommitted', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('ReadCommitted', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('RepeatableRead', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Expect('UpdLock', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_Card_SecondKeyNoFilter_LocalToOwn()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
        Card: TestPage "BVFC Card";
    begin
        Initialize();
        E.Get(1);
        Card.Trap();
        Page.Run(Page::"BVFC Card", E);
        Log.Arm(1, '');
        Card.KeyToOwn.Invoke();
        Observer.Observe('second key', Log.Take());
        Card.Close();
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_Card_SecondKeyNoFilter_LocalToPart()
    var
        Observer: Codeunit "BP Observer";
        E: Record "BVFC Entry";
        Card: TestPage "BVFC Card";
    begin
        Initialize();
        E.Get(1);
        Card.Trap();
        Page.Run(Page::"BVFC Card", E);
        Log.Arm(1, '');
        Card.KeyToPart.Invoke();
        Observer.Observe('second key', Log.Take());
        Card.Close();
        Observer.Expect('second key', 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_Card_Company_LocalToOwn()
    var
        Observer: Codeunit "BP Observer";
        R: Record Company;
        Card: TestPage "BVFC Company Card";
    begin
        Initialize();
        R.Get(CompanyName());
        Card.Trap();
        Page.Run(Page::"BVFC Company Card", R);
        Card.LocalToOwn.Invoke();
        Observer.Observe('filter', Log.Take());
        Card.Close();
        Observer.Expect('filter', 'f={} key=Name asc=Yes grp=0');
        Observer.Verify();
    end;

    [Test]
    procedure ByValueFacts_Card_Integer_LocalToOwn()
    var
        Observer: Codeunit "BP Observer";
        R: Record Integer;
        Card: TestPage "BVFC Integer Card";
    begin
        Initialize();
        R.Get(4);
        Card.Trap();
        Page.Run(Page::"BVFC Integer Card", R);
        Card.LocalToOwn.Invoke();
        Observer.Observe('filter', Log.Take());
        Card.Close();
        Observer.Expect('filter', 'f={} key=Number asc=Yes grp=0');
        Observer.Verify();
    end;

    [MessageHandler]
    procedure HandleMessage(Text: Text[1024])
    begin
    end;
}