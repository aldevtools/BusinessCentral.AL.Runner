// A report that sets its own language, then the session's (itself or in a second report), and reads a caption.
report 50139 "QFNB Session Language"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    trigger OnPreReport()
    var
        Q: Query "QFNB Setter Flow";
        Inner: Report "QFNB Session Language";
    begin
        if Own <> 0 then
            CurrReport.Language := Own;
        if InInner then begin
            Inner.Prepare(0, Session, false, Names);
            Inner.Run();
        end else
            if Session <> 0 then
                GlobalLanguage(Session);
        if (Own <> 0) and ((Session = 0) or InInner) then
            Names.Add(Q.ColumnCaption(NTwo));
    end;

    procedure Prepare(NewOwn: Integer; NewSession: Integer; NewInInner: Boolean; NewNames: List of [Text])
    begin
        Own := NewOwn;
        Session := NewSession;
        InInner := NewInInner;
        Names := NewNames;
    end;

    var
        Own: Integer;
        Session: Integer;
        InInner: Boolean;
        Names: List of [Text];
}
