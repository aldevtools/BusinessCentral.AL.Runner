reportextension 61821 "NB Lib Falling" extends "NB Falling"
{
    dataset { add(Head) { column(LibCol; 'Lib') { } } }
    trigger OnPreReport()
    begin
        Log.Add('Lib');
    end;

    var
        Log: Codeunit "NB Log";
}

reportextension 61822 "NB Lib Rising" extends "NB Rising"
{
    dataset { add(Head) { column(LibCol; 'Lib') { } } }
    trigger OnPreReport()
    begin
        Log.Add('Lib');
    end;

    var
        Log: Codeunit "NB Log";
}

reportextension 61823 "NB Lib Labels" extends "NB Labels"
{
    dataset { add(Head) { column(LibCol; 'Lib') { } } }
    labels { LibLabel = 'Lib'; }
}

reportextension 61824 "NB Lib Two Labels" extends "NB Two Labels"
{
    dataset { add(Head) { column(LibCol; 'Lib') { } } }
    labels
    {
        LibLabel = 'Lib';
        LibSecondLabel = 'Lib2';
    }
}

reportextension 61825 "NB Lib Chain Labels" extends "NB Chain Labels"
{
    dataset { add(Head) { column(LibCol; 'Lib') { } } }
    labels { LibLabel = 'Lib'; }
}

reportextension 61826 "NB Lib Chain" extends "NB Chain"
{
    dataset { add(Head) { column(LibCol; 'Lib') { } } }
    trigger OnPreReport()
    begin
        Log.Add('Lib');
    end;

    var
        Log: Codeunit "NB Log";
}

reportextension 61827 "NB Lib Partly" extends "NB Partly"
{
    dataset { add(Head) { column(LibCol; 'Lib') { } } }
}

reportextension 61828 "NB Lib Holder" extends "NB Holder"
{
    dataset { add(Head) { column(LibCol; 'Lib') { } } }
}

reportextension 61829 "NB Lib One App Second" extends "NB One App Labels"
{
    dataset { add(Head) { column(SecondCol; 'Second') { } } }
    labels { SecondLabel = 'Second'; }
}

reportextension 61820 "NB Lib One App First" extends "NB One App Labels"
{
    dataset { add(Head) { column(FirstCol; 'First') { } } }
    labels { FirstLabel = 'First'; }
}
