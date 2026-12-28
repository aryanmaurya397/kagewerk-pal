// Stand-in senses, so her behaviour can be run and tested on Linux. Not part of the Windows app.
#include "Senses.h"
#include <QWindow>

Senses::Seen Senses::look() { Seen s; s.floorY = m_win->height() - 48; s.homeX = m_win->width() - 300; return s; }
void Senses::readPower(int &, bool &) {}
int Senses::readCpu() { return 5; }
bool Senses::readDark() { return true; }
double Senses::idleSeconds() { return 10; }
void Senses::start() {}
void Senses::finish() {}
bool Senses::autostart() const { return false; }
void Senses::setAutostart(bool) {}
bool Senses::freshBoot() const { return false; }
