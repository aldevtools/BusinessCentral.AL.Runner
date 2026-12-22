// The copy at the call that a table procedure's xRec or an OnValidate's xRec gets flags the test only when code reads that
// xRec (a field read, a record method on it, a copy from it). A procedure or an OnValidate that never reads xRec passes as
// on main. The extension pair shows the order of two code extensions of one app inside a placement main served.
table 51760 "NXC Plain"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30])
        {
            trigger OnValidate()
            var
                Log: Codeunit "NXC Log";
            begin
                if Log.Mode() = 'valread' then
                    Log.Add('V x=' + xRec.Name);
            end;
        }
        field(3; Note; Text[30]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    trigger OnModify()
    var
        Log: Codeunit "NXC Log";
    begin
        case Log.Mode() of
            'noread':
                Rec.Touch();
            'noreadunqualified':
                Touch();
            'read':
                Log.Add('P x=' + Rec.ReadX());
            'method':
                Log.Add('P n=' + Format(Rec.CountX()));
            'copy':
                Log.Add('P x=' + Rec.CopyX());
            'valnoread', 'valread':
                Rec.Validate(Name, 'v');
        end;
    end;

    procedure Touch()
    begin
        Note := 'touched';
    end;

    procedure ReadX(): Text
    begin
        exit(xRec.Name);
    end;

    procedure CountX(): Integer
    begin
        exit(xRec.Count());
    end;

    procedure CopyX(): Text
    var
        Other: Record "NXC Plain";
    begin
        Other := xRec;
        exit(Other.Name);
    end;
}

table 51761 "NXC Pair"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

// Ids against names: "NXC Pair Z" has the lower id, "NXC Pair A" the lower name.
tableextension 51762 "NXC Pair Z" extends "NXC Pair"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NXC Log";
    begin
        Log.Add('Z x=' + xRec.Name);
    end;
}

tableextension 51763 "NXC Pair A" extends "NXC Pair"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NXC Log";
    begin
        Log.Add('A x=' + xRec.Name);
    end;
}

codeunit 51764 "NXC Read Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NXC Log";

    [Test]
    procedure Modify_ProcNoXrecRead()
    begin
        ModifyIn('noread');
        Check('');
    end;

    [Test]
    procedure Modify_UnqualifiedProcNoXrecRead()
    begin
        ModifyIn('noreadunqualified');
        Check('');
    end;

    [Test]
    procedure Modify_ProcReadsXrecField()
    begin
        ModifyIn('read');
        Check('P x=b');
    end;

    [Test]
    procedure Modify_ProcRunsMethodOnXrec()
    begin
        ModifyIn('method');
        Check('P n=1');
    end;

    [Test]
    procedure Modify_ProcCopiesXrec()
    begin
        ModifyIn('copy');
        Check('P x=b');
    end;

    [Test]
    procedure Modify_ValidateNoXrecRead()
    begin
        ModifyIn('valnoread');
        Check('');
    end;

    [Test]
    procedure Modify_ValidateReadsXrec()
    begin
        ModifyIn('valread');
        Check('V x=b');
    end;

    [Test]
    procedure Insert_TwoCodeExtsOneApp_PinnedPlacement()
    var
        P: Record "NXC Pair";
    begin
        Log.Reset('', '');
        P.Id := 1;
        P.Name := 'n';
        P.Insert(true);
        Check('Z x=n ; A x=n');
    end;

    local procedure ModifyIn(Mode: Text)
    var
        R: Record "NXC Plain";
    begin
        R.DeleteAll();
        R.Id := 1;
        R.Name := 'a';
        R.Insert();
        R.Name := 'b';
        Log.Reset('', Mode);
        R.Modify(true);
    end;

    local procedure Check(Expected: Text)
    begin
        if Log.Dump() <> Expected then
            Error('Expected <%1>, got <%2>', Expected, Log.Dump());
    end;
}
