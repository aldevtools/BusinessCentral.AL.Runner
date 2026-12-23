pageextension 70200 "MX PA Y" extends "MX PA"
{
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Hit('A.qy', '(' + Format(CloseAction) + ')'));
    end;

    trigger OnClosePage()
    begin
        Cfg.Hit('A.cy', '');
    end;

    var
        Cfg: Codeunit "MX Cfg";
}

pageextension 70201 "MX PB Y" extends "MX PB"
{
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Hit('B.qy', '(' + Format(CloseAction) + ')'));
    end;

    trigger OnClosePage()
    begin
        Cfg.Hit('B.cy', '');
    end;

    var
        Cfg: Codeunit "MX Cfg";
}

pageextension 70202 "MX PC Y" extends "MX PC"
{
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Hit('C.qy', '(' + Format(CloseAction) + ')'));
    end;

    trigger OnClosePage()
    begin
        Cfg.Hit('C.cy', '');
    end;

    var
        Cfg: Codeunit "MX Cfg";
}

pageextension 70203 "MX C0 Y" extends "MX C0"
{
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Hit('H.qy', '(' + Format(CloseAction) + ')'));
    end;

    trigger OnClosePage()
    begin
        Cfg.Hit('H.cy', '');
    end;

    var
        Cfg: Codeunit "MX Cfg";
}

pageextension 70204 "MX C2 Y" extends "MX C2"
{
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Hit('H.qy', '(' + Format(CloseAction) + ')'));
    end;

    trigger OnClosePage()
    begin
        Cfg.Hit('H.cy', '');
    end;

    var
        Cfg: Codeunit "MX Cfg";
}

pageextension 70205 "MX L0 Y" extends "MX L0"
{
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Cfg.Hit('H.qy', '(' + Format(CloseAction) + ')'));
    end;

    trigger OnClosePage()
    begin
        Cfg.Hit('H.cy', '');
    end;

    var
        Cfg: Codeunit "MX Cfg";
}

