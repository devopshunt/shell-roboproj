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
SCRIPT_DIR=$pwd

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

dnf module disable nodejs -y &>> $LOGS_FILE
dnf module enable nodejs:20 -y &>> $LOGS_FILE
dnf install nodejs -y &>> $LOGS_FILE
VALIDATE $? "Installing Nodejs version 20"

id roboshop
if [ $? -ne 0 ]; then
     useradd --system --home /app --shell /sbin/nologin --comment "roboshop system user" roboshop &>> $LOGS_FILE
     VALIDATE $? "Creating system user roboshop"
else
     echo  -e "System User Roboshop already created ... $Y SKIPPING $N"
fi          


rm -rf /app
VALIDATE $? "removing the code in folder"

rm rf /tmp/user.zip
VALIDATE $? "Removing user zip if exists"

mkdir -p /app &>> $LOGS_FILE
VALIDATE $? "creating app directory"


curl -o /tmp/user.zip https://roboshop-artifacts.s3.amazonaws.com/user-v3.zip &>> $LOGS_FILE
cd /app 
unzip /tmp/user.zip &>> $LOGS_FILE
VALIDATE $? "Download and extract user folder"

npm install &>> $LOGS_FILE
VALIDATE $? "Installing the dependencies"


cp $SCRIPT_DIR/user.service /etc/systemd/system/user.service
VALIDATE $? "Creating custom systemctl service"

systemctl enable user &>> $LOGS_FILE
systemctl start user &>> $LOGS_FILE
VALIDATE $? "Restarting user service after changes"
