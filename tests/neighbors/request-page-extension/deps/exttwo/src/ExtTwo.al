// A second reportextension of the base report, in an app of its own, with a request page trigger.
reportextension 72080 "N10580 Dep Ext Two" extends "N10580 Dep Base Two"
{
    requestpage
    {
        trigger OnOpenPage()
        var
            L: Codeunit "N10580 Dep Log";
        begin
            L.Add('ext two open');
        end;
    }
    trigger OnPreReport()
    var
        L: Codeunit "N10580 Dep Log";
    begin
        L.Add('ext two pre');
    end;
}

// Its id is above the id of the main app's extension of the same report: against the dependency path.
reportextension 72280 "N10580 Dep Ext Three" extends "N10580 Dep Base Three"
{
    requestpage
    {
        trigger OnOpenPage()
        var
            L: Codeunit "N10580 Dep Log";
        begin
            L.Add('ext three dep open');
        end;
    }
    trigger OnPreReport()
    var
        L: Codeunit "N10580 Dep Log";
    begin
        L.Add('ext three dep pre');
    end;
}
