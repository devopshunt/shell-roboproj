#!/bin/bash

####STEPS TO BE PERFORMED#####
##Script should run with root access###
##


LOGS_FOLDER="/var/log/roboshop"
sudo mkdir -p $LOGS_FOLDER
sudo chown -R ec2-user:ec2-user $LOGS_FOLDER
sudo chmod -R $LOGS_FOLDER
LOGS_FILE="$LOGS_FOLDER/$0.log"
TIMESTAMP=$(date "+%Y-%m-%d %H:%M:%S")

USERID=$(id -u)
R="\e[31m"
G="\e[32m"
Y="\e[33m"
N="\e[0m"

if [ $USERID -ne 0 ]; then
    echo -e "$R Please run the script with root access $N" | tee -a $LOGS_FILE
    exit 1
fi    

VALIDATE (){
     if [ $1 -ne 0 ]; then
        echo -e "$2 .....$R FAILURE $N" | tee -a $LOGS_FILE
        exit 1   
     else
        echo -e "$2 ...$G SUCCESS $N" |tee -a $LOGS_FILE
     fi   
}

dnf module disable redis -y &>> $LOGS_FILE 
dnf module enable redis:7 -y &>> $LOGS_FILE
dnf install redis -y &>> $LOGS_FILE
VALIDATE $? "Installing Redis:7"

sed -i -e 's/127.0.0.1/0.0.0.0/g' -e '/protected-mode/ c protected-mode no' /etc/redis/redis.conf
VALIDATE $? "Allowing remote connections"

systemctl enable redis &>> $LOGS_FILE
systemctl start redis &>> $LOGS_FILE
VALIDATE $? "Started Redis"