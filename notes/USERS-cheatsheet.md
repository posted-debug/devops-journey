#flashcards/linux-users

# Пользователи, группы, sudo, особые права

## Где что лежит

| Файл | Что там | Кто читает |
| --- | --- | --- |
| `/etc/passwd` | пользователи: `имя:x:UID:GID:описание:домашняя папка:shell` | все |
| `/etc/shadow` | хеши паролей и сроки их действия | только root |
| `/etc/group` | группы: `имя:x:GID:участники` | все |
| `/etc/sudoers`, `/etc/sudoers.d/` | кому и что можно через sudo | только root |

- UID 0 — root. На Ubuntu обычные пользователи начинаются с UID 1000, ниже — системные (`www-data`, `syslog` и т.д.).
- У пользователя одна **основная** группа (GID в `/etc/passwd`) и сколько угодно **дополнительных** (в `/etc/group`).

## Кто я и кто есть

```bash
whoami                  # имя текущего пользователя
id                      # UID, GID и все группы
id posted               # то же для другого пользователя
groups                  # только группы
getent passwd posted    # строка пользователя (работает и с LDAP, не только с файлом)
getent group sudo       # кто в группе sudo
```

## Управление пользователями и группами

```bash
sudo useradd -m -s /bin/bash test     # создать с домашней папкой и bash
sudo passwd test                      # задать пароль
sudo usermod -aG docker test          # добавить в группу docker (-a обязательно!)
sudo gpasswd -d test docker           # убрать из группы
sudo groupadd devs                    # создать группу
sudo usermod -L test / -U test        # заблокировать / разблокировать вход
sudo userdel -r test                  # удалить вместе с домашней папкой
```

- `usermod -G docker` **без `-a`** заменит все дополнительные группы на одну docker — человек вылетит из sudo.
- Новая группа начинает действовать после перелогина (или `newgrp docker` в текущей сессии).
- На Ubuntu есть ещё `adduser` — то же, но интерактивно.

## Владелец файла

```bash
sudo chown posted file            # сменить владельца
sudo chown posted:devs file       # владельца и группу
sudo chgrp devs file              # только группу
sudo chown -R www-data:www-data /var/www/site   # рекурсивно
```

## sudo

- `sudo команда` — выполнить от root. Спрашивает **твой** пароль, а не пароль root.
- На Ubuntu право на sudo даёт членство в группе `sudo` (на RHEL/CentOS — `wheel`).
- `sudo -l` — что мне разрешено. `sudo -i` — войти в shell root. `su -` — то же, но нужен пароль root.
- sudoers правят только через `sudo visudo`: он проверяет синтаксис. Сломанный sudoers = sudo не работает ни у кого.
- Свои правила лучше класть отдельным файлом: `sudo visudo -f /etc/sudoers.d/deploy`.

```
posted  ALL=(ALL:ALL) ALL                                # всё, с паролем
%devs   ALL=(ALL) /usr/bin/systemctl restart nginx       # группе devs — только это
deploy  ALL=(ALL) NOPASSWD: /usr/bin/systemctl restart app
```

## Особые биты: suid, sgid, sticky

| Бит | Число | На файле | На каталоге | В `ls -l` |
| --- | --- | --- | --- | --- |
| suid | 4 | запускается с правами **владельца** файла | — | `rws` на месте x владельца |
| sgid | 2 | запускается с правами **группы** файла | новые файлы получают **группу каталога** | `rws` на месте x группы |
| sticky | 1 | — | удалить файл может только его владелец | `t` на месте x остальных |

```bash
ls -l /usr/bin/passwd       # -rwsr-xr-x — suid: обычный пользователь меняет /etc/shadow
ls -ld /tmp                 # drwxrwxrwt — sticky: писать могут все, удалять только своё
chmod u+s file   # или chmod 4755 file
chmod g+s dir    # или chmod 2775 dir — общая папка команды
chmod +t dir     # или chmod 1777 dir
find / -perm -4000 -type f 2>/dev/null    # все suid-файлы в системе
```

- Большая `S` или `T` — бит стоит, а `x` под ним нет. Почти всегда это ошибка.
- suid на bash-скрипты Linux не действует — только на бинарники.
- Лишний suid-файл — классическая дыра: через него обычный пользователь становится root. Поэтому `find -perm -4000` — одна из первых проверок при аудите.

## Что попробовать руками (в WSL безопасно)

```bash
sudo useradd -m -s /bin/bash test && sudo passwd test
sudo groupadd devs && sudo usermod -aG devs test && id test
sudo mkdir /srv/shared && sudo chgrp devs /srv/shared && sudo chmod 2775 /srv/shared
sudo -u test touch /srv/shared/a && ls -l /srv/shared     # группа файла — devs
sudo mkdir /srv/box && sudo chmod 1777 /srv/box
touch /srv/box/mine && sudo -u test rm /srv/box/mine      # Operation not permitted
# убрать за собой:
sudo userdel -r test; sudo groupdel devs; sudo rm -r /srv/shared /srv/box
```

---

## Карточки

Поля строки в `/etc/passwd` :: `имя:x:UID:GID:описание:домашняя папка:shell`
Где хранятся хеши паролей и кто может их читать? :: `/etc/shadow`, только root
UID у root :: 0
С какого UID начинаются обычные пользователи в Ubuntu? :: С 1000, ниже — системные
Все группы пользователя posted :: `id posted` или `groups posted`
Создать пользователя test с домашней папкой и bash :: `sudo useradd -m -s /bin/bash test`
Добавить test в группу docker, не выкинув из других групп :: `sudo usermod -aG docker test`
Что будет после `usermod -G docker test` без `-a`? :: Все дополнительные группы заменятся на одну docker — например, пропадёт sudo
Добавил себя в группу, а прав нет. Почему? :: Группы применяются при входе: перелогинься или `newgrp группа`
Удалить пользователя вместе с домашней папкой :: `sudo userdel -r test`
Сменить владельца и группу файла :: `sudo chown user:group file`
Чей пароль спрашивает sudo, а чей su? :: sudo — твой, su — пароль root
Какая группа даёт право на sudo в Ubuntu и в RHEL? :: `sudo` и `wheel`
Чем править sudoers и почему не обычным редактором? :: `sudo visudo` — проверяет синтаксис; сломанный sudoers ломает sudo всем
Что мне разрешено через sudo? :: `sudo -l`
Разрешить группе devs только перезапуск nginx :: В sudoers: `%devs ALL=(ALL) /usr/bin/systemctl restart nginx`
Что делает suid на файле? Пример :: Программа запускается с правами владельца файла. `/usr/bin/passwd` — меняет `/etc/shadow` от root
Что даёт sgid на каталоге? :: Новые файлы внутри получают группу каталога — так делают общие папки команды
Что даёт sticky bit? Где он стоит по умолчанию? :: В каталоге удалить файл может только его владелец. `/tmp` — `drwxrwxrwt`
Права для общей папки команды: группа пишет, файлы наследуют группу :: `chmod 2775 dir`
`chmod 4755`, `2775`, `1777` — что за первая цифра? :: 4 — suid, 2 — sgid, 1 — sticky
В `ls -l` видно `rwS`. Что не так? :: suid стоит, а права x нет — почти всегда ошибка
Найти все suid-файлы в системе :: `find / -perm -4000 -type f 2>/dev/null`
Почему лишний suid-файл опасен? :: Через него обычный пользователь может выполнить код от root
Работает ли suid на bash-скриптах? :: Нет, Linux игнорирует его для скриптов — только бинарники
