FROM tomcat:10.1-jdk21-temurin

COPY gameoflife.war /usr/local/tomcat/webapps/gameoflife.war

EXPOSE 8080
