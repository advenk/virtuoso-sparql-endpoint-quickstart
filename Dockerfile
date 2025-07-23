FROM openlink/virtuoso-opensource-7

# Set environment variables
ENV DBA_PASSWORD=admin123
ENV VIRT_PARAMETERS_NUMBEROFBUFFERS=2000
ENV VIRT_PARAMETERS_MAXDIRTYBUFFERS=400

# Copy RDF data into the container
COPY data/ /usr/share/proj/

# Copy the loading script
COPY load_data.sh /load_data.sh
RUN chmod +x /load_data.sh

# Copy the startup script
COPY start.sh /start.sh
RUN chmod +x /start.sh

# Expose ports
EXPOSE 8890 1111

# Use custom startup script
CMD ["/start.sh"] 