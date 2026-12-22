tableextension 51756 "NXS B Two 1" extends "NXS A Two"
{
    trigger OnInsert()
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Add(xRec.Name);
    end;
}

tableextension 51757 "NXS B Two 2" extends "NXS A Two"
{
    trigger OnInsert()
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Add(xRec.Name);
    end;
}

tableextension 51758 "NXS B Five" extends "NXS A Five"
{
    trigger OnInsert()
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Add(xRec.Name);
    end;
}

tableextension 51759 "NXS B Own" extends "NXS A Own"
{
    trigger OnInsert()
    var
        Log: Codeunit "NXS Log";
    begin
        Log.Add(xRec.Name);
    end;
}


tableextension 51791 "NXS B Mixed Empty" extends "NXS A Mixed"
{
    trigger OnModify()
    begin
    end;

    trigger OnInsert()
    begin
    end;
}
