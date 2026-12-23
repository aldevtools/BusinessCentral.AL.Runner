namespace Neighbor.Ext;

using Neighbor.Zeta;

tableextension 50172 "Ext Row Public Ext" extends "Ext Row"
{
    procedure PingExt()
    begin
        OnPing();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPing()
    begin
    end;
}
