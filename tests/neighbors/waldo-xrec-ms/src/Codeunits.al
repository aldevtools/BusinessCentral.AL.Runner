// The callers of the call-site tests: a codeunit whose OnRun inserts or deletes, the same with TableNo and through a local
// procedure, and subscribers of a codeunit's integration and business events, a table's integration event and a table event.

codeunit 54801 "NXS Poster"
{
    trigger OnRun()
    var
        Log: Codeunit "NXS Log";
        Loc: Record "NXS Loc";
        P: Record "NXS Parent";
    begin
        case Log.GetMode() of
            'ins':
                begin
                    Loc.Init();
                    Loc."Entry No." := 3;
                    Loc.Validate(Name, 'CALLER');
                    Loc.Insert(true);
                end;
            'del':
                begin
                    Loc.Get(3);
                    Loc.Delete(true);
                end;
            'parent':
                begin
                    P."Entry No." := 1;
                    P.Insert(true);
                end;
        end;
    end;
}

codeunit 54802 "NXS Poster TableNo"
{
    TableNo = "NXS Loc";

    trigger OnRun()
    var
        Loc: Record "NXS Loc";
    begin
        Loc.Init();
        Loc."Entry No." := 3;
        Loc.Validate(Name, 'CALLER');
        Loc.Insert(true);
    end;
}

codeunit 54803 "NXS Poster Nested"
{
    trigger OnRun()
    begin
        DoInsert();
    end;

    local procedure DoInsert()
    var
        Loc: Record "NXS Loc";
    begin
        Loc.Init();
        Loc."Entry No." := 3;
        Loc.Validate(Name, 'CALLER');
        Loc.Insert(true);
    end;
}

codeunit 54804 "NXS Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NXS Events", 'OnRaised', '', false, false)]
    local procedure OnRaised(Kind: Text)
    var
        Loc: Record "NXS Loc";
    begin
        case Kind of
            'ins':
                begin
                    Loc.Init();
                    Loc."Entry No." := 3;
                    Loc.Validate(Name, 'CALLER');
                    Loc.Insert(true);
                end;
            'del':
                begin
                    Loc.Get(3);
                    Loc.Delete(true);
                end;
            'subproc':
                DoInsert();
        end;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NXS Events", 'OnBizRaised', '', false, false)]
    local procedure OnBizRaised(Kind: Text)
    var
        Loc: Record "NXS Loc";
    begin
        Loc.Init();
        Loc."Entry No." := 3;
        Loc.Validate(Name, 'CALLER');
        Loc.Insert(true);
    end;

    [EventSubscriber(ObjectType::Table, Database::"NXS Parent", 'OnParentRaised', '', false, false)]
    local procedure OnParentRaised(Kind: Text)
    var
        Loc: Record "NXS Loc";
    begin
        Loc.Init();
        Loc."Entry No." := 3;
        Loc.Validate(Name, 'CALLER');
        Loc.Insert(true);
    end;

    [EventSubscriber(ObjectType::Table, Database::"NXS Parent", 'OnAfterInsertEvent', '', false, false)]
    local procedure OnParentInserted(var Rec: Record "NXS Parent")
    var
        Log: Codeunit "NXS Log";
        Loc: Record "NXS Loc";
    begin
        if Log.GetMode() <> 'tableevent' then
            exit;
        Loc.Init();
        Loc."Entry No." := 3;
        Loc.Validate(Name, 'CALLER');
        Loc.Insert(true);
    end;

    local procedure DoInsert()
    var
        Loc: Record "NXS Loc";
    begin
        Loc.Init();
        Loc."Entry No." := 3;
        Loc.Validate(Name, 'CALLER');
        Loc.Insert(true);
    end;
}
