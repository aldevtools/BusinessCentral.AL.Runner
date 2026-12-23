// The cells of NestAloneObjects.al. Each test expects the write of xRec to reach the record, as main serves it where its
// nest gate holds, and fails with the state it read.
codeunit 52303 "NB3 NA Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB3 NA Log";

    local procedure Check(Mode: Text; Got: Text)
    var
        Expected: Text;
    begin
        if Mode.EndsWith(':marked') then
            Expected := 'Yes'
        else
            Expected := 'K';
        if Got <> Expected then
            Error('%1', Got);
    end;

    local procedure Plain(Mode: Text)
    var
        R: Record "NB3 NA Row";
    begin
        R.DeleteAll();
        Log.Reset(Mode);
        R.Code := 'R1';
        R.Insert();
        R.Validate(K, 'V');
        Check(Mode, Log.State(R));
    end;

    local procedure Temp(Mode: Text)
    var
        R: Record "NB3 NA Row" temporary;
    begin
        Log.Reset(Mode);
        R.Code := 'R1';
        R.Insert();
        R.Validate(K, 'V');
        Check(Mode, Log.State(R));
    end;

    local procedure Bulk(Mode: Text; Modify: Boolean)
    var
        D: Record "NB3 NA Driver";
        R: Record "NB3 NA Row";
    begin
        R.DeleteAll();
        D.DeleteAll();
        D.Code := 'D1';
        D.Insert();
        Log.Reset(Mode);
        if Modify then
            D.ModifyAll(N, 1, true)
        else
            D.DeleteAll(true);
        Check(Mode, Log.Dump());
    end;

    local procedure ByRef(Mode: Text)
    var
        R: Record "NB3 NA Row";
        RR: RecordRef;
        F: FieldRef;
    begin
        R.DeleteAll();
        Log.Reset(Mode);
        R.Code := 'R1';
        R.Insert();
        RR.GetTable(R);
        F := RR.Field(2);
        F.Validate('V');
        RR.SetTable(R);
        if Log.Marked() then
            Check(Mode, Format(RR.MarkedOnly()))
        else
            Check(Mode, RR.Field(2).GetFilter());
    end;

    [Test]
    procedure Plain_SetRange()
    begin
        Plain('none:range');
    end;

    [Test]
    procedure Plain_MarkedOnly()
    begin
        Plain('none:marked');
    end;

    [Test]
    procedure DeleteAll_SetRange()
    begin
        Bulk('none:range', false);
    end;

    [Test]
    procedure DeleteAll_MarkedOnly()
    begin
        Bulk('none:marked', false);
    end;

    [Test]
    procedure ModifyAll_SetRange()
    begin
        Bulk('none:range', true);
    end;

    [Test]
    procedure ModifyAll_MarkedOnly()
    begin
        Bulk('none:marked', true);
    end;

    [Test]
    procedure Temporary_SetRange()
    begin
        Temp('none:range');
    end;

    [Test]
    procedure Temporary_MarkedOnly()
    begin
        Temp('none:marked');
    end;

    [Test]
    procedure RecordRef_SetRange()
    begin
        ByRef('none:range');
    end;

    [Test]
    procedure RecordRef_MarkedOnly()
    begin
        ByRef('none:marked');
    end;

    [Test]
    procedure After_currentkey_SetRange()
    begin
        Plain('currentkey:range');
    end;

    [Test]
    procedure After_currentkey_MarkedOnly()
    begin
        Plain('currentkey:marked');
    end;

    [Test]
    procedure After_ascending_SetRange()
    begin
        Plain('ascending:range');
    end;

    [Test]
    procedure After_ascending_MarkedOnly()
    begin
        Plain('ascending:marked');
    end;

    [Test]
    procedure After_currentkey_ascending_SetRange()
    begin
        Plain('currentkey+ascending:range');
    end;

    [Test]
    procedure After_currentkey_ascending_MarkedOnly()
    begin
        Plain('currentkey+ascending:marked');
    end;

    [Test]
    procedure After_ascendingflag_SetRange()
    begin
        Plain('ascendingflag:range');
    end;

    [Test]
    procedure After_ascendingflag_MarkedOnly()
    begin
        Plain('ascendingflag:marked');
    end;

    [Test]
    procedure After_setview_SetRange()
    begin
        Plain('setview:range');
    end;

    [Test]
    procedure After_setview_MarkedOnly()
    begin
        Plain('setview:marked');
    end;

    [Test]
    procedure After_markedonly_SetRange()
    begin
        Plain('markedonly:range');
    end;

    [Test]
    procedure After_markedonly_MarkedOnly()
    begin
        Plain('markedonly:marked');
    end;

    [Test]
    procedure After_mark_SetRange()
    begin
        Plain('mark:range');
    end;

    [Test]
    procedure After_mark_MarkedOnly()
    begin
        Plain('mark:marked');
    end;

    [Test]
    procedure After_clearmarks_SetRange()
    begin
        Plain('clearmarks:range');
    end;

    [Test]
    procedure After_clearmarks_MarkedOnly()
    begin
        Plain('clearmarks:marked');
    end;

    [Test]
    procedure After_filtergroup_SetRange()
    begin
        Plain('filtergroup:range');
    end;

    [Test]
    procedure After_filtergroup_MarkedOnly()
    begin
        Plain('filtergroup:marked');
    end;

    [Test]
    procedure After_loadfields_SetRange()
    begin
        Plain('loadfields:range');
    end;

    [Test]
    procedure After_loadfields_MarkedOnly()
    begin
        Plain('loadfields:marked');
    end;

    [Test]
    procedure After_security_SetRange()
    begin
        Plain('security:range');
    end;

    [Test]
    procedure After_security_MarkedOnly()
    begin
        Plain('security:marked');
    end;

    [Test]
    procedure After_otherfilter_SetRange()
    begin
        Plain('otherfilter:range');
    end;

    [Test]
    procedure After_otherfilter_MarkedOnly()
    begin
        Plain('otherfilter:marked');
    end;

    [Test]
    procedure After_copyfilters_SetRange()
    begin
        Plain('copyfilters:range');
    end;

    [Test]
    procedure After_copyfilters_MarkedOnly()
    begin
        Plain('copyfilters:marked');
    end;

    [Test]
    procedure After_reset_SetRange()
    begin
        Plain('reset:range');
    end;

    [Test]
    procedure After_reset_MarkedOnly()
    begin
        Plain('reset:marked');
    end;

    [Test]
    procedure Nested_SetRange()
    begin
        Plain('nested:range');
    end;

    [Test]
    procedure Nested_MarkedOnly()
    begin
        Plain('nested:marked');
    end;

    [Test]
    procedure Nested_AfterCurrentKey_SetRange()
    begin
        Plain('nested-currentkey:range');
    end;

    [Test]
    procedure Nested_AfterCurrentKey_MarkedOnly()
    begin
        Plain('nested-currentkey:marked');
    end;
}
