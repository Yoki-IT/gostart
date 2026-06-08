#!/bin/bash

# Проверка, запущен ли скрипт от имени root (идентификатор пользователя UID должен быть равен 0)
if [ "$EUID" -ne 0 ]; then
    echo -e "\033[0;31m[-] Ошибка: Для работы скрипта 'gostart' требуются права суперпользователя (root/sudo).\033[0m"
    echo -e "Пожалуйста, запустите его снова через sudo:\n"
    echo -e "    \033[1;33msudo gostart\033[0m\n"
    exit 1


# Цвета для красивого вывода в терминал
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color (Сброс цвета)

# Функция для отображения меню
show_menu() {
    clear
    echo -e "${GREEN}=====================================${NC}"
    echo -e "       ИНТЕРАКТИВНОЕ МЕНЮ 'GOSTART'  "
    echo -e "${GREEN}=====================================${NC}"
    echo "1. Обновление системы (apt update & upgrade)"
    echo "2. Изменение SSH-порта"
    echo "3. Установка и базовая настройка UFW"
    echo "4. Выход из скрипта"
    echo -e "${GREEN}=====================================${NC}"
    echo -n "Выберите пункт меню [1-4]: "
}

# Функция 1: Обновление системы
update_system() {
    echo -e "\n${YELLOW}[*] Начинаем обновление системы...${NC}"
    # Обновляем списки пакетов и сами пакеты без лишних вопросов (-y)
    sudo apt update && sudo apt upgrade -y
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}[+] Система успешно обновлена!${NC}"
    else
        echo -e "${RED}[-] Произошла ошибка при обновлении.${NC}"
    fi
    read -n 1 -s -r -p "Нажмите любую клавишу для возврата в меню..."
}

# Функция 2: Изменение порта SSH
change_ssh_port() {
    echo -e "\n${YELLOW}[*] Изменение порта SSH${NC}"
    read -p "Введите новый порт SSH (например, 2222): " NEW_PORT

    # Простая проверка: введены ли только цифры и находится ли порт в допустимом диапазоне
    if [[ ! "$NEW_PORT" =~ ^[0-9]+$ ]] || [ "$NEW_PORT" -lt 1 ] || [ "$NEW_PORT" -gt 65535 ]; then
        echo -e "${RED}[-] Некорректный порт! Введите число от 1 до 65535.${NC}"
        read -n 1 -s -r -p "Нажмите любую клавишу..."
        return
    fi

    # Меняем директиву Port или добавляем её, если закомментирована
    if grep -q "^#Port " /etc/ssh/sshd_config; then
        sudo sed -i "s/^#Port .*/Port $NEW_PORT/" /etc/ssh/sshd_config
    elif grep -q "^Port " /etc/ssh/sshd_config; then
        sudo sed -i "s/^Port .*/Port $NEW_PORT/" /etc/ssh/sshd_config
    else
        echo "Port $NEW_PORT" | sudo tee -a /etc/ssh/sshd_config > /dev/null
    fi

    # Перезапускаем службу SSH для применения настроек
    sudo systemctl restart sshd
    
    echo -e "${GREEN}[+] Порт SSH успешно изменен на $NEW_PORT!${NC}"
    echo -e "${YELLOW}[ВАЖНО] Не закрывайте текущую сессию терминала, пока не проверите подключение в новом окне!${NC}"
    read -n 1 -s -r -p "Нажмите любую клавишу для возврата в меню..."
}

# Функция 3: Настройка файрвола UFW
setup_ufw() {
    echo -e "\n${YELLOW}[*] Установка и настройка файрвола UFW...${NC}"
    
    # Устанавливаем UFW, если его нет
    sudo apt install ufw -y

    # Узнаем текущий порт SSH, чтобы случайно не заблокировать самих себя
    CURRENT_SSH_PORT=$(grep "^Port " /etc/ssh/sshd_config | awk '{print $2}')
    if [ -z "$CURRENT_SSH_PORT" ]; then
        CURRENT_SSH_PORT=22 # Если порт не задан явно, по умолчанию используется 22
    fi

    echo -e "${YELLOW}[*] Разрешаем порт SSH ($CURRENT_SSH_PORT)...${NC}"
    sudo ufw allow "$CURRENT_SSH_PORT"/tcp

    # Включаем UFW без интерактивного запроса подтверждения (--force)
    sudo ufw --force enable
    
    echo -e "${GREEN}[+] UFW включен. Текущий статус файрвола:${NC}"
    sudo ufw status verbose
    
    read -n 1 -s -r -p "Нажмите любую клавишу для возврата в меню..."
}

# Главный цикл программы (бесконечный, пока не выберут пункт 4)
while true; do
    show_menu
    read choice
    case $choice in
        1) update_system ;;
        2) change_ssh_port ;;
        3) setup_ufw ;;
        4) echo -e "\n${GREEN}Выход. До свидания!${NC}"; exit 0 ;;
        *) echo -e "\n${RED}[-] Неверный выбор. Пожалуйста, выберите от 1 до 4.${NC}" && sleep 2 ;;
    esac
done
