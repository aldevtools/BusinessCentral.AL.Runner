reportextension 61811 "NB Dep Falling" extends "NB Falling"
{
    dataset { add(Head) { column(DepCol; 'Dep') { } } }
    trigger OnPreReport()
    begin
        Log.Add('Dep');
    end;

    var
        Log: Codeunit "NB Log";
}

reportextension 61832 "NB Dep Rising" extends "NB Rising"
{
    dataset { add(Head) { column(DepCol; 'Dep') { } } }
    trigger OnPreReport()
    begin
        Log.Add('Dep');
    end;

    var
        Log: Codeunit "NB Log";
}

reportextension 61813 "NB Dep Labels" extends "NB Labels"
{
    dataset { add(Head) { column(DepCol; 'Dep') { } } }
    labels { DepLabel: Label 'Dep'; }
}

reportextension 61814 "NB Dep Two Labels" extends "NB Two Labels"
{
    dataset { add(Head) { column(DepCol; 'Dep') { } } }
    labels { DepLabel: Label 'Dep'; }
}

reportextension 61815 "NB Dep Chain Labels" extends "NB Chain Labels"
{
    dataset { add(Head) { column(DepCol; 'Dep') { } } }
    labels { DepLabel: Label 'Dep'; }
}

reportextension 61816 "NB Dep Chain" extends "NB Chain"
{
    dataset { add(Head) { column(DepCol; 'Dep') { } } }
    trigger OnPreReport()
    begin
        Log.Add('Dep');
    end;

    var
        Log: Codeunit "NB Log";
}

reportextension 61817 "NB Dep Partly" extends "NB Partly"
{
    dataset { add(Head) { column(DepCol; 'Dep') { } } }
}

reportextension 61818 "NB Dep Holder" extends "NB Holder"
{
    dataset { add(Head) { column(DepCol; 'Dep') { } } }
}
