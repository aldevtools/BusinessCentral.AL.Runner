// Count and IsEmpty with a filter on a lookup, under lookup keys the runner did not sort before, while the lookup source
// may not be read: refused. Each test would end with its answer as its error.
codeunit 75999 "REC KLC Count Neighbors"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "REC KLC Data";

    local procedure Ask(Which: Text; Composed: Boolean; FilterOn: Text)
    var
        L: Record "REC KLC Line";
        Mock: Codeunit "Permissions Mock";
        Found: Text;
    begin
        Data.Initialize();
        if Composed then
            L.SetCurrentKey("Group No.", "Group Code")
        else
            L.SetCurrentKey("Group Code");
        case FilterOn of
            'Code':
                L.SetRange("Group Code", 'G2');
            'Text':
                L.SetFilter("Group Text", '<>zz');
            'No':
                L.SetRange("Group No.", 5);
        end;
        Mock.Start();
        Mock.Set('REC KLC None');
        if TryAsk(L, Which, Found) then;
        Mock.ClearAssignments();
        Mock.Stop();
        Error(Found);
    end;

    [TryFunction]
    local procedure TryAsk(var L: Record "REC KLC Line"; Which: Text; var Found: Text)
    begin
        if Which = 'Count' then
            Found := Format(L.Count())
        else
            Found := Format(L.IsEmpty(), 0, 2);
    end;

    [Test]
    procedure Count_Code_Code() begin Ask('Count', false, 'Code'); end;

    [Test]
    procedure Empty_Code_Code() begin Ask('IsEmpty', false, 'Code'); end;

    [Test]
    procedure Count_Code_Text() begin Ask('Count', false, 'Text'); end;

    [Test]
    procedure Empty_Code_Text() begin Ask('IsEmpty', false, 'Text'); end;

    [Test]
    procedure Count_Code_No() begin Ask('Count', false, 'No'); end;

    [Test]
    procedure Empty_Code_No() begin Ask('IsEmpty', false, 'No'); end;

    [Test]
    procedure Count_NoCode_Code() begin Ask('Count', true, 'Code'); end;

    [Test]
    procedure Empty_NoCode_Code() begin Ask('IsEmpty', true, 'Code'); end;
}
