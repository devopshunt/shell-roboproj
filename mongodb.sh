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


cp mongo.repo /etc/yum.repos.d/mongo.repo
VALIDATE $? "Adding Mongo Repo"

##INstalling Mongo####
dnf install mongodb -y &>> $LOGS_FILE
VALIDATE $? "Installing MongoDB"

##Enable and Start the service###
systemctl enable --now mongodb
VALIDATE $? "Starting and enabling MongoDB"

###Do the changes in the config file using SED editor###
sed -i 's/127.0.0.1/0.0.0.0/g' /etc/mongodb.conf
VALIDATE $? "Allowing remote connections to MongoDB"

systemctl restart mongodb
VALIDATE $? "Restarting MongoDB"