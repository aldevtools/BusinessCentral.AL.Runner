reportextension 61795 "NB Top Chain Labels" extends "NB Chain Labels"
{
    dataset { add(Head) { column(TopCol; 'Top') { } } }
    labels { TopLabel: Label 'Top'; }
}

reportextension 61796 "NB Top Chain" extends "NB Chain"
{
    dataset { add(Head) { column(TopCol; 'Top') { } } }
    trigger OnPreReport()
    begin
        Log.Add('Top');
    end;

    var
        Log: Codeunit "NB Log";
}
